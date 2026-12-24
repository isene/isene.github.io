---
layout: post
title: Brix OS
permalink: /brix/
---

![Brix OS in toy brick colours](/assets/posts/brix-os.png)

### One brick, several bricks, all the Brix

Brix OS is my own operating system. Claude and I write it in assembly, from the first instruction to the full OS.

It is built like Lego. A small base, and bricks that snap onto it. One for the screen, one for the keyboard, one for wifi... Each brick does one job.

### Why

I want an OS where I own every layer. When something breaks, I can follow the issue all the way down and fix it at the root.

And I want more battery life than Linux gives me, on the same laptop.

### What it does today

- It boots on my laptop and runs my whole desktop: the CHasm window manager, terminal and shell.
- It runs Linux programs unchanged. My browser, my editor, my file manager, Claude Code, my Fe2O3 programs and funkey games.
- A brick can be swapped while the system runs. So can the base. No more reboots to update anything.
- It has its own driver for the graphics chip. The browser scrolls at 60 pictures a second.
- Video plays with sound.
- It uses all the cores, and lets them sleep when there is no work.
- At rest it draws 2.58 W with the screen lit, beating my extremely tuned Linux.

It is not quite my daily driver yet. That is the goal. Well within reach.

### Read more

- The code: [github.com/isene/brix](https://github.com/isene/brix). Public domain.
- [The course](https://raw.githack.com/isene/brix/master/COURSE.html): how the OS works, in thirteen lessons.
- [The Atlas](https://raw.githack.com/isene/brix/master/ATLAS.html): a map of every brick and how they talk.

### The story so far

- [Simple OS is now Brix OS](/2026/12/Brix-OS.html)
- [Simple OS draws with the graphics chip](/2026/12/SimpleOS-Graphics-Chip.html)
- [Simple OS: a milestone](/2026/12/SimpleOS-Milestone.html)
- [SlopOS → Simple OS](/2026/12/SlopOS-SimpleOS.html)
