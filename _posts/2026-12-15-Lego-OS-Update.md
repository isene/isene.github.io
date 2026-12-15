---
layout: post
comments: true
title: "Lego OS: an update"
image: /assets/posts/lego-os-battery.jpg
tags: [Geekery, Technology]
thread: CHasm and assembly
---

![A laptop built of toy bricks, with a full battery on its screen](/assets/posts/lego-os-battery.jpg)

Nine days ago I wrote about my [Simple Lego Open Project OS](/2026/12/Lego-OS.html). The next step was to boot it on a real laptop. And then ensure the battery doesn't drain like mad.

It booted on my laptop. And the battery was gone in no time.

I'm obsessed with battery drain.

## The battery

A week ago the laptop drew 15 to 17 watts while doing nothing. Now it draws 3.25 watts, with the screen on at 60% brightness. Linux on the same laptop draws between 2.7 and 3.25.

Most of the progress came from putting things to sleep:

- **The CPU.** The laptop has 16 cores. One does the work, and the other 15 sleep as deep as they can.
- **The screen.** A still picture is now shown by the panel itself, so the chip can rest. That saved a whole watt.
- **The cards nobody uses.** The big NVIDIA card has its power cut.
- **The timer.** It woke the CPU 100 times a second. With nothing to do, it now wakes it 13 times.

With Claude Code open it draws half a watt more. I found two reasons today and fixed them. I have yet to measure what that saves.

The goal is to get *below* Linux.

## What it has

- **Bricks.** The OS is a small base with 14 bricks on it. A brick that crashes is unplugged, and most are started again.
- **Live swap.** I can replace a brick while the OS runs. I swapped the USB brick on the laptop, and the disk came back by itself.
- **Linux programs run unchanged.** The linux brick answers about 150 of Linux's system calls.
- **A login screen, and a ciphered disk.** My files are locked with a passphrase.
- **It lives beside Linux.** I pick Linux, Windows or the Lego OS when the laptop starts.
- **231 tests** run before each new version. There have been 220 versions so far.

It is still pure assembly, now some 30,000 lines of it.

This will make for a secure and robust OS - much like how an aircraft carrier is built. And... an OS that can be fully upgraded without rebooting. Similar to how Lisp was designed with the ability to hotswap functions on-the-fly.

## What it runs

- The whole [CHasm](https://github.com/isene/chasm) desktop: the display server, the window manager, the status bar, the terminal and the shell
- My Rust programs: the file manager [pointer](https://github.com/isene/pointer), the editor [scribe](https://github.com/isene/scribe), the calendar [tock](https://github.com/isene/tock), [astro](https://github.com/isene/astro) for the night sky and [gluon](https://github.com/isene/gluon) for mail
- More than 80 everyday tools, like ls, grep, sort and awk, most of them written in [Simpler](https://github.com/isene/simpler)
- ssh
- Claude Code. So Claude now works on the OS from inside the OS.

![The CHasm desktop on the Lego OS: the status bar on top, and a terminal below it](/assets/posts/lego-os-desktop.png)

My browser [gaze](https://github.com/isene/gaze), Syncthing and an ssh server run in a virtual machine. They have yet to prove themselves on the laptop.

## The drivers

| On the laptop | In a virtual machine only | Missing |
|---|---|---|
| Intel screen, with brightness | Sound | Sound on the laptop |
| Keyboard and touchpad | Virtual disk | Bluetooth |
| USB keyboards, mice and sticks | Virtual network card | Camera |
| Intel wifi, with WPA2 | | 3D graphics |
| NVMe disk | | Fingerprint reader |
| Battery and lid | | Suspend |

The touchpad works as a plain mouse. These are drivers for MY laptop. Yours will need other bricks.

## Next: files without folders

A file in a folder tree is stuck in one place. But a photo of the Moon from my telescope belongs in astronomy, in photos and in December 2026.

So the files will lie flat on the disk, each with tags. A tag can belong to a wider tag: solar physics is part of astrophysics, and astrophysics is part of astronomy. When I want a folder tree, I ask for one. Or a timeline. Or a tree of the sciences. They are all views of the same files.

I call it TFS, the Tagged File System. I have the design, but the code is still to be written.

The idea is old:

- **1965:** The [Multics file system](https://www.multicians.org/fjcc4.html) is described as "a basic tree hierarchy of files". We have lived in that tree ever since.
- **1991:** The [Semantic File System](https://en.wikipedia.org/wiki/Semantic_file_system) from MIT reads a path as a question. You open a folder that does not exist, and get the files that match.
- **1997:** BeOS gets the [Be File System](https://en.wikipedia.org/wiki/Be_File_System). Files have attributes, and you can search them like a database. It lives on in Haiku.
- **2003:** Microsoft shows [WinFS](https://en.wikipedia.org/wiki/WinFS), and gives it up in 2006. Bill Gates later called it his greatest disappointment at Microsoft.
- **2009:** Margo Seltzer and Nicholas Murphy at Harvard write [Hierarchical File Systems Are Dead](https://www.usenix.org/conference/hotos-xii/hierarchical-file-systems-are-dead).
- **Since then:** [TMSU](https://tmsu.org) and Tagsistant put tags on top of the files you already have on Linux.

The folders are still here. One reason is that somebody has to do the tagging, and nobody can be bothered. But now I have Claude for that. A true flat file system with tags can finally be realized.

Stay tuned...

---

Link to this post: https://isene.org/2026/12/Lego-OS-Update.html
