---
layout: post
comments: true
title: "Simple OS draws with the graphics chip"
image: /assets/posts/sos-gpu.png
tags: [Geekery, Technology]
thread: CHasm and assembly
---

![Five boxes in a row: gaze, WebKit, Mesa, the gpu brick and the Intel chip](/assets/posts/sos-gpu.png)

Two days ago I wrote about [a milestone for Simple OS](/2026/12/SimpleOS-Milestone.html). Here's the next one.

## The graphics chip

Simple OS has its own driver for the Intel graphics chip in my laptop, the i915. Written in assembly, like the rest of the OS.

Until today the CPU drew every pixel. A web page, a video, a scroll... Now my browser hands the drawing to the chip.

Mesa is the same library that draws on Linux. It needed no change. It calls Simple OS like it does on Linux.

It needs polishing. Scrolling is not as smooth as on Linux yet. That'ss next.

Some 300 versions in 17 days. Each one passed the whole test suite before it went out.

At rest it draws 2.67 W, with the chip as the default.

Stay tuned...

## Technical details

- 313 versions since 5 December, 0.0.285 to 0.0.313 in the last two days.
- The gpu brick: about 1,000 lines of assembly. It wakes the chip, hands it a program's batch, and tells the program when the batch has ended.
- Programs talk to it the way Mesa's iris driver talks to Linux's xe driver.
- GTK and WebKit both draw through the chip.
- 128 queues for programs, each with its own context on the chip.
- 2.67 W at rest with the chip as the default. Better than Linux.
- The test suite has 310 checks.
- The [course](https://raw.githack.com/isene/slopos/master/COURSE.html) and the [Atlas](https://raw.githack.com/isene/slopos/master/ATLAS.html).

---

Link to this post: https://isene.org/2026/12/SimpleOS-Graphics-Chip.html
