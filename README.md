<img src="assets/images/app_icon.png" width="96" alt="daeri app icon">

# daeri

> your personal little world.

**daeri** is a cozy, offline-first micro-journaling and life companion app where you can write down your thoughts, organize your days, track media & habits, and level up a 16-bit rpg hero just by living your life.

think of it as your own tiny corner of the internet, 100% local and private on your device.

<p align="center">
  <img src="docs/images/home.png" width="30%" alt="home feed with journal entries, tags, and a saved post">
  <img src="docs/images/health.png" width="30%" alt="monthly planner with a book club meeting and a family dinner">
  <img src="docs/images/quest.png" width="30%" alt="daeri quest with hero stats, daily bounties, and a weekly raid">
</p>

## features

daeri has grown a lot since v1.0.0 — here is what you can do right now:

### journaling & memories
- **daets & threaded replies** — write posts, pin, save, like, echo, quote, and link daets together. includes an optional `edit daets` toggle in settings (off by default for an authentic diary feel) supporting both daets and replies.
- **rich attachments** — attach multiple photos (hold to save), videos, voice notes, 30s song snippets, location stamps, weather stamps, and custom tags.
- **time capsules** — lock a daet until a future date so it opens when the time is right.
- **scrapbook albums & creative cards** — curate memories into albums with editable cover pages, paper themes, washi tape accents, and collage export, or export polaroid cards, 4-cut photobooth strips, cinema tickets, and library cards.
- **weekly rollcall** — on sundays, choose up to 10 photos from daets and replies posted during the selected week. export a collage or browse your archive. to change a saved rollcall, delete it and create a new one.
- **daeri mixtape & day recaps** — replay songs attached to your daets or pick a date to see that day's recap.

### plan, habits & media
- **plan calendar** — month, day timetable, and task views with priorities, subtasks, and local reminders.
- **habit tracker** — scheduled daily habits with streaks, completion calendar, and reminders.
- **cycle tracker** — dedicated tab for period logging, symptom notes, and local cycle predictions.
- **media diary** — log, rate, and review anime, films, books, and manga with **media wrapped** summaries.

### daeri quest (16-bit rpg) & garden
- **context-aware daily bounties** — 3 daily quests matched to your real pending tasks, habits, and garden items, with a 1x/day `reroll`.
- **hero jobs & prestige awakening** — unlock hero jobs at lv. 5 and awaken through prestige branches (`t2` lv. 30, `t3` lv. 60, `t4` lv. 99).
- **gear, forge & fusion** — equip weapons, armor, charms, and companions with set bonuses, epic/legendary perks, duplicate rating merges, `+lv` upgrade transfers, and named star prism fusion.
- **gear collection** — discover 22 new pieces per slot, from common to legendary. the codex lists your highest rarities first. forge lists show five rows at a time, with `more` and `less` controls for each section.
- **companion bond & expeditions** — feed flower treats for bond perks and send idle companions on 4–8h expeditions.
- **dungeon, weekly raid & starlight tower** — dynamic weekly boss power scaling, weekly modifiers, tower boss floors every 10 floors, plus **daily purchase limits** per item in the star shard shop and **weekly run limits** for dungeon (`10/wk`), raid (`5/wk`), and tower (`3/day`, `12/wk`).
- **cozy garden, codex & badges** — grow 15 plant species with gacha pity and fertilizer tickets, unlock achievement badges, and collect entries in the codex for passive hero bonuses.

### profile, widgets & privacy
- **expense tracker & daeri digest** — track daily spending, export monthly totals by category, and view periodic activity digests.
- **android home screen widgets** — theme-synced (`light` / `dark` / `system`) and resizable widgets: `daeri schedule`, `today media` (with direct `+1` progress), `daeri habits`, `memory frame`, and `garden & quest`.
- **100% offline & portable** — local SQLite storage with SHA-256 media deduplication, biometric/PIN app lock, manual `.zip` backup export & restore, and Shorebird OTA patch support on Android.

## what's a daets?

a **daets** is what we call a post on daeri — basically a tweet, but just for you.

## built with

- [Flutter](https://flutter.dev/) — UI framework
- [Dart](https://dart.dev/) — programming language
- [SQLite (`sqflite`)](https://www.sqlite.org/) — local database
- [Provider](https://pub.dev/packages/provider) — state management
- [GoRouter](https://pub.dev/packages/go_router) — navigation
- [Shorebird](https://shorebird.dev/) — Android OTA patches

## installation

1. go to the [releases](https://github.com/aandrsta/daeri/releases) page
2. download the latest apk for your device
3. install and enjoy — everything stays local on your device

you can also clone this repo and run or build it locally with Flutter.

## project status

daeri is actively maintained at **v6.4.1** as a 100% offline, local-first app.

- **latest:** shop daily item limits & weekly battle limits (dungeon, raid, tower), reply editing, theme-synced dynamic Android home widgets, context-aware daily bounties, and sunday-only interactive photo stack rollcall.
- **core:** daets & replies, scrapbook albums & visual cards, plan/habits/cycle hub, media diary, expenses, cozy garden, and daeri quest rpg.

## a little note

built with love, curiosity, and a little help from Gemini 4 Hydrogen. thanks for stopping by.

---
