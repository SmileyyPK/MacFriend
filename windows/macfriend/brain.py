"""Maszyna stanów smoczka: decyzje, timery, nastrój, dymki i efekty (odpowiednik PetBrain.swift).

Wszystkie timery to jednorazowe QTimer.singleShot – w spoczynku nic nie liczy klatek.
Każdy rodzaj zadania ma własny „żeton”: nowe zadanie unieważnia poprzednie tego rodzaju.
"""

from __future__ import annotations

import datetime as dt
import random
import time
from typing import TYPE_CHECKING, Callable, Optional

from PySide6.QtCore import QTimer

from . import reminders, system
from .appearance import NO_EXTRAS, SeasonalExtras
from .drawing import Geometry, Pose
from .effects import ParticleEmitter
from .funfacts import FunFacts, reading_time
from .i18n import tr
from .reminders import ReminderClock
from .store import BUBBLE_FREQUENCIES, AppearanceStore, Settings

if TYPE_CHECKING:
    from .pet import PetController

RESTING = {"idle", "sleepy", "sitting", "sittingOnWindow"}


class Jobs:
    """Zadania z opóźnieniem, które można anulować (odpowiednik Task.sleep + cancel)."""

    def __init__(self) -> None:
        self._tokens: dict[str, int] = {}

    def cancel(self, kind: str) -> None:
        self._tokens[kind] = self._tokens.get(kind, 0) + 1

    def after(self, kind: str, seconds: float, action: Callable[[], None], cancel_previous: bool = True) -> None:
        if cancel_previous:
            self.cancel(kind)
        token = self._tokens.get(kind, 0)

        def fire() -> None:
            if self._tokens.get(kind, 0) == token:
                action()
        QTimer.singleShot(max(0, int(seconds * 1000)), fire)


class PetBrain:
    def __init__(self, settings: Settings, appearance: AppearanceStore,
                 reduce_motion: Callable[[], bool] = system.reduce_motion,
                 idle_seconds: Callable[[], float] = system.seconds_since_last_input,
                 battery: Callable[[], Optional[tuple[int, bool]]] = system.battery) -> None:
        self.settings = settings
        self.appearance = appearance
        self.reduce_motion = reduce_motion
        self.idle_seconds = idle_seconds
        self.battery = battery
        self.mover: Optional["PetController"] = None
        self.particles = ParticleEmitter()
        self.fun_facts = FunFacts(settings.path.parent)
        self.jobs = Jobs()
        self.on_change: Callable[[], None] = lambda: None

        self.state = "idle"
        self.facing_left = False
        self.walk_phase = 0.0
        self.is_stepping = False
        self.airborne = False
        self.perched = False
        self.is_yawning = False
        self.bubble: Optional[str] = None
        self.bubble_since = 0.0
        self.dragon_size = 100.0
        self.is_running = False
        self._last_petting = 0.0
        self._last_chase_end = -1e9
        self.event_extras: SeasonalExtras = NO_EXTRAS  # piżamka po północy, czapeczka w urodziny
        self.is_tired = False  # słaba bateria – smoczek zachowuje się jak w nocy
        self._water = ReminderClock(resets_after_away=False)
        self._break = ReminderClock(resets_after_away=True)
        self.pending_reminder: Optional[str] = None  # przypomnienie, z którym smoczek idzie do kursora
        self._last_battery_check = -1e9
        self._idle_timer = QTimer()
        self._idle_timer.setInterval(5000)
        self._idle_timer.timeout.connect(self.idle_tick)

    # ---------- poza dla widoku ----------

    @property
    def pose(self) -> Pose:
        p = Pose(facing_left=self.facing_left, walk_phase=self.walk_phase, airborne=self.airborne)
        s = self.state
        if s in ("walking", "chasingCursor"):
            p.walking = self.is_stepping
        elif s == "sitting":
            p.sitting = True
        elif s == "sittingOnWindow":
            p.sitting = not self.airborne
        elif s == "sleepy":
            p.mood = "sleepy"
        elif s == "sleeping":
            p.mood, p.sitting = "sleeping", not self.airborne
        elif s == "held":
            p.held, p.mood = True, "surprised"
        elif s == "falling":
            p.mood = "surprised" if self.airborne else "normal"
        elif s == "celebrating":
            p.mood = "happy"
        elif s == "petted":
            p.mood, p.sitting = "happy", self.perched
        if self.is_yawning and s != "sleeping":
            p.mood = "yawning"
        if p.airborne:
            p.walking = p.sitting = False
        return p

    def changed(self) -> None:
        self.on_change()

    # ---------- cykl życia ----------

    def start(self) -> None:
        if self.is_running:
            return
        self.is_running = True
        self._idle_timer.start()
        self._start_bubble_loop(first=True)
        self.rest()

    def stop(self) -> None:
        self.is_running = False
        for kind in ("state", "bubbleLoop", "bubbleHide", "yawn"):
            self.jobs.cancel(kind)
        self._idle_timer.stop()
        self.bubble = None
        self.is_yawning = self.airborne = self.is_stepping = False
        if self.mover:
            self.mover.stop_motion()
        self.state = "idle"
        self.changed()

    # ---------- przejścia ----------

    def rest(self) -> None:
        """Powrót do spokojnego stanu odpowiedniego do miejsca i pory dnia."""
        if not self.is_running:
            return
        if self.mover and self.mover.is_perched:
            self.enter("sittingOnWindow")
        else:
            self.enter("sleepy" if self.sleepy_time else "idle")

    @property
    def sleepy_time(self) -> bool:
        """Noc albo słaba bateria: smoczek częściej ziewa i siada."""
        return self.settings.is_night() or self.is_tired

    def enter(self, new: str) -> None:
        self.jobs.cancel("state")
        if new != "walking":
            self.pending_reminder = None
        self.state = new
        mover = self.mover
        if new in ("idle", "sleepy"):
            if mover:
                mover.stop_motion()
            self._schedule(self._rest_duration(), self._decide)
        elif new == "walking":
            if mover:
                mover.walk(mover.random_walk_target(), self.walk_speed)
        elif new == "sitting":
            if mover:
                mover.stop_motion()

            def done() -> None:
                if self.sleepy_time or random.random() < 0.3:
                    self.yawn()
                self.rest()
            self._schedule(random.uniform(6, 14) / self.activity, done)
        elif new == "sittingOnWindow":
            if mover:
                mover.stop_motion()
            self._schedule(random.uniform(15, 40), self._hop_down)
        elif new == "chasingCursor":
            if mover:
                mover.start_chase(self.walk_speed * 2.6)
            self._schedule(10, self._tired_of_chasing)
        elif new in ("sleeping", "held"):
            if mover:
                mover.stop_motion()
        elif new == "celebrating":
            if mover:
                mover.stop_motion()
            self._celebrate()
        elif new == "petted":
            if mover:
                mover.stop_motion()
            self._purr()
        self.changed()

    def _schedule(self, seconds: float, action: Callable[[], None]) -> None:
        self.jobs.after("state", seconds, action)

    def _then(self, seconds: float, action: Callable[[], None]) -> None:
        """Kolejny krok tego samego zadania (nie anuluje bieżącego żetonu)."""
        self.jobs.after("state", seconds, action, cancel_previous=False)

    @property
    def activity(self) -> float:
        return max(0.3, self.settings.activity)

    def _rest_duration(self) -> float:
        return random.uniform(2, 5) / self.activity * (1.6 if self.reduce_motion() else 1)

    @property
    def walk_speed(self) -> float:
        return (42 * self.settings.walkSpeed * (self.dragon_size / 100) ** 0.5 * (0.7 if self.reduce_motion() else 1)
                * (0.7 if self.is_tired else 1))

    # ---------- decyzje (losowanie z wagami) ----------

    def _decide(self) -> None:
        if not self.is_running:
            return
        if self.mover and self.mover.follow_cursor_screen_if_needed():
            self._schedule(2, self.rest)
            return
        night = self.sleepy_time
        options = ([("walk", 30), ("sit", 35), ("window", 5), ("yawn", 20), ("look", 10)] if night
                   else [("walk", 65), ("sit", 15), ("window", 8), ("yawn", 5), ("look", 7)])
        if not self.settings.windowSitting:
            options = [o for o in options if o[0] != "window"]
        if self.reduce_motion():
            options = [(c, w * 0.4 if c == "walk" else w) for c, w in options]
        choice = random.choices([c for c, _ in options], weights=[w for _, w in options])[0]
        if choice == "walk":
            self.enter("walking")
        elif choice == "sit":
            self.enter("sitting")
        elif choice == "window":
            if not self._jump_onto_window():
                self.enter("sitting")
        elif choice == "yawn":
            self.yawn()
            self._schedule(3, self.rest)
        else:  # rozglądanie się
            self.facing_left = not self.facing_left
            if random.random() < 0.3:
                self.happy_puff()
            self.changed()
            self._schedule(3, self.rest)

    def did_arrive(self) -> None:
        if self.state != "walking":
            return
        self.is_stepping = False
        if self.pending_reminder:
            text, self.pending_reminder = self.pending_reminder, None
            self._show_reminder(text)
            return
        if random.random() < 0.15:
            self.enter("sitting")
        else:
            self.rest()

    # ---------- okna ----------

    def _jump_onto_window(self) -> bool:
        mover = self.mover
        perch = mover.choose_perch() if mover else None
        if perch is None:
            return False
        self.jobs.cancel("state")
        self.state = "sittingOnWindow"
        self.airborne = True
        mover.jump(perch)
        self.changed()
        return True

    def _hop_down(self) -> None:
        if self.state != "sittingOnWindow" or not self.mover or not self.mover.is_perched:
            self.rest()
            return
        self.enter("falling")
        self.airborne = True
        self.mover.hop_off()
        self.changed()

    def perch_lost(self) -> None:
        if self.state == "held":
            return
        self.enter("falling")
        self.airborne = True
        if self.mover:
            self.mover.fall(0, 0)
        self.changed()

    # ---------- lądowanie ----------

    def did_bounce(self, impact: float) -> None:
        self._squash(min(1.0, impact / 1200))

    def did_land(self, on_perch: bool, impact: float) -> None:
        self.airborne = False
        self._squash(min(1.0, impact / 900))
        if not self.is_running:
            self.changed()
            return
        if on_perch:
            self.enter("sittingOnWindow")
        else:
            self.rest()

    def _squash(self, strength: float) -> None:
        if strength > 0.05 and self.mover:
            self.mover.play_landing(strength)

    # ---------- mysz ----------

    def clicked(self, cursor_x: float) -> None:
        if not self.is_running:
            return
        if self.state == "sleeping":
            self._wake_up()
            return
        if self.state in RESTING and self.mover:
            self.facing_left = cursor_x < self.mover.foot[0]
            self.changed()

    def double_clicked(self) -> None:
        # W locie nie przerywamy ruchu – smoczek nie może zawisnąć w powietrzu.
        if not self.is_running or self.state == "held" or self.airborne:
            return
        self.is_yawning = False
        self.enter("celebrating")

    def drag_began(self) -> None:
        self.pending_reminder = None
        self.is_yawning = False
        self.airborne = False
        self.enter("held")

    def drag_ended(self, vx: float, vy: float) -> None:
        self.enter("falling")
        self.airborne = True
        if self.mover:
            self.mover.fall(vx, vy)
        self.changed()

    def summoned(self) -> None:
        self.particles.puff(50, 60)
        self.enter("falling")
        self.airborne = True
        if self.mover:
            self.mover.fall(0, 0)
        self.changed()

    # ---------- głaskanie ----------

    def petting_detected(self) -> None:
        if not self.is_running or self.airborne:
            return
        self._last_petting = time.monotonic()
        if self.state == "sleeping":
            self.particles.hearts(*self._heart_origin())
        elif self.state in ("idle", "sleepy", "sitting", "sittingOnWindow", "walking"):
            self.enter("petted")

    def _purr(self) -> None:
        """Mruczenie z serduszkami, dopóki trwa głaskanie."""
        if self.settings.bubblesEnabled:
            self.say(tr("Mrrr…", "Purrr…"))

        def loop() -> None:
            if time.monotonic() - self._last_petting > 1.4:
                self.happy_puff()
                self._then(0.6, self.rest)
                return
            self.particles.hearts(*self._heart_origin())
            self._then(0.45, loop)
        self._then(0, loop)

    # ---------- gonienie kursora ----------

    def cursor_wiggled(self) -> None:
        if (not self.is_running or not self.settings.cursorChasing or self.reduce_motion() or self.pending_reminder
                or not self.mover or self.mover.is_perched
                or self.state not in ("idle", "sleepy", "walking", "sitting")
                or time.monotonic() - self._last_chase_end <= 15):
            return
        self.enter("chasingCursor")

    def _tired_of_chasing(self) -> None:
        self._last_chase_end = time.monotonic()
        if self.mover:
            self.mover.stop_motion()
        if self.settings.bubblesEnabled:
            self.say(tr("Uff… muszę odpocząć", "Phew… I need a rest"))
        self.enter("sitting")

    def chase_lost_cursor(self) -> None:
        if self.state != "chasingCursor":
            return
        self._last_chase_end = time.monotonic()
        self.rest()

    # ---------- radość ----------

    def _celebrate(self) -> None:
        jumps = 0 if self.reduce_motion() else 2
        self.happy_puff()

        def jump(n: int) -> None:
            if n >= jumps:
                self._then(1.2 if jumps == 0 else 0.5, self.rest)
                return
            if self.mover:
                self.mover.play_hop()

            def landed() -> None:
                self._squash(0.6)
                self.particles.sparks(*self._head_center(), count=3)
                self._then(0.22, lambda: jump(n + 1))
            self._then(0.38, landed)
        jump(0)

    def happy_puff(self) -> None:
        """Szczęśliwy smoczek: kółeczka dymu i iskierki."""
        nx, ny = self._mirrored(Geometry(self.appearance.current).face(4, 6))
        self.particles.smoke(nx, ny, self.facing_left)
        self.particles.sparks(*self._head_center(), count=2 if self.reduce_motion() else 5)

    # ---------- sen i bezczynność ----------

    def _fall_asleep(self) -> None:
        self.is_stepping = False
        self.enter("sleeping")

    def _wake_up(self) -> None:
        if self.state != "sleeping":
            return
        self.yawn()
        if self.settings.bubblesEnabled and random.random() < 0.5:
            self.say(random.choice([tr("Już nie śpię!", "I'm awake!"), tr("Dzień dobry! ☀️", "Good morning! ☀️"),
                                    tr("Witaj z powrotem!", "Welcome back!")]))
        self.rest()

    def yawn(self) -> None:
        if self.is_yawning:
            return
        self.is_yawning = True
        self.changed()

        def stop() -> None:
            self.is_yawning = False
            self.changed()
        self.jobs.after("yawn", 2.2, stop)

    def idle_tick(self) -> None:
        """Co 5 s: bezczynność użytkownika, tryb nocny, śnieg."""
        if not self.is_running:
            return
        idle = self.idle_seconds()
        limit = max(1, self.settings.sleepAfterMinutes) * 60
        if self.state == "sleeping":
            if idle < 4:
                self._wake_up()
        elif idle >= limit and not self.airborne and (self.state in RESTING or self.state == "walking"):
            self._fall_asleep()

        night = self.settings.is_night()
        if self.state == "idle" and night:
            self.enter("sleepy")
        elif self.state == "sleepy" and not night:
            self.enter("idle")
        if night and idle < 120:
            self._maybe_bedtime_bubble()

        if (self.settings.seasonal_extras().winter_outfit
                and (self.state in RESTING or self.state == "sleeping") and random.random() < 0.025):
            self.particles.snow()

        self._events_tick(idle)
        self._reminders_tick(idle)

    # ---------- przypomnienia (woda, przerwa od ekranu) ----------

    def _reminders_tick(self, idle: float) -> None:
        self._water.tick(5, idle)
        self._break.tick(5, idle)
        if self.pending_reminder or self.bubble is not None or idle >= 60:
            return
        s = self.settings
        if s.breakReminder and self._break.is_due(s.breakEveryMinutes):
            if self.remind(reminders.screen_break()):
                self._break.reset()
        elif s.waterReminder and self._water.is_due(s.waterEveryMinutes):
            if self.remind(reminders.water()):
                self._water.reset()

    def remind(self, text: str) -> bool:
        """Smoczek podchodzi do kursora i mówi przypomnienie. False, gdy teraz nie może (np. jest niesiony)."""
        if (not self.is_running or self.airborne
                or not (self.state in RESTING or self.state in ("walking", "sleeping"))):
            return False
        if self.state == "sleeping":
            self._wake_up()
        mover = self.mover
        target = mover.reminder_walk_target() if mover and not self.reduce_motion() else None
        if target is None or abs(target - mover.foot[0]) <= 30:
            self._show_reminder(text)
            return True
        self.enter("walking")
        self.pending_reminder = text
        mover.walk(target, self.walk_speed * 1.8)
        return True

    def _show_reminder(self, text: str) -> None:
        if self.mover:
            from PySide6.QtGui import QCursor
            self.facing_left = QCursor.pos().x() < self.mover.foot[0]
        self.happy_puff()
        self.say(text, duration=9)
        self.enter("sittingOnWindow" if self.mover and self.mover.is_perched else "sitting")

    # ---------- zdarzenia (bateria, północ, urodziny) ----------

    def _events_tick(self, idle: float, now: Optional[dt.datetime] = None) -> None:
        now = now or dt.datetime.now()
        active = idle < 120
        s = self.settings

        # Słaba bateria: sprawdzana co 30 s.
        if time.monotonic() - self._last_battery_check >= 30:
            self._last_battery_check = time.monotonic()
            state = self.battery()
            low = s.batteryReaction and system.is_low_battery(state, self.is_tired)
            if low != self.is_tired:
                self.is_tired = low
                if low:
                    self.yawn()
                    self.say(reminders.low_battery(), duration=6)
                    if self.state == "idle":
                        self.enter("sleepy")
                elif s.batteryReaction and state is not None and not state[1]:
                    self.happy_puff()
                    self.say(reminders.charged())

        nightcap = party_hat = False
        # Piżamka od północy do rana; raz na noc smoczek mówi, że ją zakłada.
        if s.pajamas and s.is_pajama_time(now):
            nightcap = True
            key = s.midnight_key(now)
            if active and s.last_midnight_night != key and self.state != "held" and not self.airborne:
                s.mark_midnight(key)
                self.particles.puff(*self._head_center())
                self.yawn()
                self.say(reminders.midnight() if now.hour == 0 else reminders.late_night(), duration=6)
        # Urodziny: czapeczka przez cały dzień, życzenia i konfetti raz w roku.
        if s.is_birthday(now.date()):
            party_hat = True
            if active and s.last_birthday_greeting != now.year and self.state != "held" and not self.airborne:
                s.mark_birthday(now.year)
                if self.state == "sleeping":
                    self._wake_up()
                self.particles.confetti(24)
                self.enter("celebrating")
                self.say(reminders.birthday(), duration=9)
            elif self.state in RESTING and random.random() < 0.02:
                self.particles.confetti()
        extras = SeasonalExtras(nightcap=nightcap, party_hat=party_hat)
        if extras != self.event_extras:
            self.event_extras = extras
            self.changed()

    def _maybe_bedtime_bubble(self) -> None:
        """„Może pora spać? 🌙” – najwyżej raz na wieczór (zapamiętywane trwale)."""
        if not self.settings.bubblesEnabled or self.state in ("sleeping", "held"):
            return
        key = self.settings.evening_key()
        if self.settings.last_bedtime_evening == key:
            return
        self.settings.mark_bedtime(key)
        self.yawn()
        self.say(tr("Może pora spać? 🌙", "Maybe it's bedtime? 🌙"), duration=4)

    # ---------- dymki ----------

    def _start_bubble_loop(self, first: bool) -> None:
        low, high = BUBBLE_FREQUENCIES[self.settings.bubbleFrequency][1]
        # Pierwsza ciekawostka szybko po starcie, żeby było wiadomo, że smoczek je zna.
        wait = random.uniform(30, 60) if first else random.uniform(low, high)

        def tick() -> None:
            shown_first = first
            if (self.settings.bubblesEnabled and self.bubble is None
                    and self.state in ("idle", "sleepy", "walking", "sitting", "sittingOnWindow")):
                if self.settings.funFactsEnabled and (first or random.random() < 0.75):
                    self.tell_fun_fact()
                else:
                    self.say(self._random_phrase())
                shown_first = False
            self._start_bubble_loop(first=shown_first)
        self.jobs.after("bubbleLoop", wait, tick)

    def tell_fun_fact(self) -> None:
        """Smoczek opowiada ciekawostkę (także na życzenie z menu)."""
        if not self.is_running or self.state == "held":
            return
        if self.state == "sleeping":
            self._wake_up()
        fact = self.fun_facts.next(only_custom=self.settings.onlyCustomFacts)
        if self.state in RESTING:
            self.happy_puff()
        self.say(tr("💡 Wiesz, że…", "💡 Did you know…") + f"\n{fact}", duration=reading_time(fact))

    def say(self, text: str, duration: float = 3) -> None:
        self.bubble = text
        self.bubble_since = time.monotonic()
        self.changed()

        def hide() -> None:
            self.bubble = None
            self.changed()
        self.jobs.after("bubbleHide", duration, hide)

    def _random_phrase(self) -> str:
        if self.is_tired:
            return random.choice([tr("Ziew… bateria…", "Yawn… battery…"), tr("Jestem taki zmęczony 🔋", "I'm so tired 🔋")])
        if self.settings.is_night():
            return random.choice([tr("Ziew…", "Yawn…"), tr("Mrrr…", "Purrr…"), tr("Robi się późno 🌙", "It's getting late 🌙"),
                                  tr("Pij wodę 💧", "Drink some water 💧")])
        name = self.appearance.current.name
        phrases = [tr("Hej!", "Hey!"), tr("Co robimy?", "What are we doing?"), tr("Mrrr…", "Purrr…"),
                   tr("Pij wodę 💧", "Drink some water 💧"), tr(f"Jestem {name}!", f"I'm {name}!"),
                   tr("Może krótka przerwa? 🌿", "Maybe a short break? 🌿"), tr("Rozprostuj plecy 🙆", "Stretch your back 🙆"),
                   tr("Dasz radę! ✨", "You can do it! ✨"), tr("Lubię tu być", "I like it here"),
                   tr("Uśmiechnij się 🙂", "Smile 🙂"),
                   tr("Ciekawe, co dziś odkryjemy?", "I wonder what we'll discover today?"), "Hop, hop!"]
        phrases.append({"winter": tr("Brrr, zimno! ❄️", "Brrr, it's cold! ❄️"),
                        "spring": tr("Pachnie wiosną 🌸", "It smells like spring 🌸"),
                        "summer": tr("Ale słoneczko! ☀️", "What a sunny day! ☀️"),
                        "autumn": tr("Szur, szur, liście 🍂", "Rustle, rustle, leaves 🍂")}[self.settings.current_season()])
        return random.choice(phrases)

    # ---------- punkty efektów (przestrzeń projektowa, z odbiciem lustrzanym) ----------

    def _mirrored(self, p) -> tuple[float, float]:
        return (100 - p.x() if self.facing_left else p.x()), p.y()

    def _heart_origin(self) -> tuple[float, float]:
        return self._mirrored(Geometry(self.appearance.current).head(0, -24))

    def _head_center(self) -> tuple[float, float]:
        return self._mirrored(Geometry(self.appearance.current).head_center)
