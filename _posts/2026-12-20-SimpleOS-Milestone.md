---
layout: post
comments: true
title: "Simple OS: a milestone"
image: /assets/posts/sos-milestone.png
tags: [Geekery, Technology]
thread: CHasm and assembly
---

![Toy bricks with five new ones on top, and two battery readings](/assets/posts/sos-milestone.png)

It may be the most fun technical project I've ever done. I've learned so much and it's such a cool journey.

Three days ago I wrote that [SlopOS will become Simple OS](/2026/12/SlopOS-SimpleOS.html). Since then Claude and I have made some 40 new versions.

## What is new

I watch video with sound in my browser. YouTube plays to the end.

The touchpad is a real touchpad. Two fingers scroll, and the pointer moves the way it does on Linux.

It uses all the cores of the laptop. Before, every program took turns on one. The other cores sleep until there is work for them, so an idle desktop is very silent.

It shares a store with Linux. Both systems read and write the same files. My mail and messages can follow me from one OS to the other.

It reads a USB stick.

It runs a thousand programs at once. The old limit was 128, and my browser with five tabs took them all.

And the battery... With the browser open, Simple OS draws 2.65 W. Linux draws 3.12 W on the same setup. I measure that again every time something changes.

![A video playing in the gaze browser on Simple OS](/assets/posts/sos-video.png)

## The 50 seconds video issue

Every YouTube video stopped after about 50 seconds. Both on Simple OS, and on my Linux desktop.

We chased that for a day. The sound plugins, the video decoder, the graphics chip, my login, the ad blocker. All were innocent.

We debugged and searched, searched and debugged. And we sifted through tons of log lines. One line was different: "this machine has no mouse".

![A chain of four boxes, from frame's missing mouse to YouTube's stopped video](/assets/posts/sos-no-mouse.png)

My display server [frame](https://github.com/isene/frame) had a list of input devices with a mouse missing from it. The browser read the list and told every page that nobody could point at anything. YouTube took that as a reason to stop sending video after a minute.

The cure was 25 lines of assembly. I own the whole stack, so I could follow the fault all the way down and fix it at the root cause.

## The course and the Atlas

The [course](https://raw.githack.com/isene/slopos/master/COURSE.html) teaches how the OS works, in thirteen lessons. The [Atlas](https://raw.githack.com/isene/slopos/master/ATLAS.html) is the map of every brick and how they talk.

## What is left

The walls around every brick, then TFS, the Tagged File System. After that comes the new name.

Stay tuned...

## Technical details

- 45 versions in three days, 0.0.241 to 0.0.285.
- Video: GStreamer with VP9 and Opus, sound through the cavs brick.
- Touchpad: a new brick for Intel's I2C bus, up to five fingers.
- Cores: up to 15 beside the first. A core joins only when programs wait.
- Big and small cores: each program gets the sort that suits it.
- Shared store: an ext4 file system in one file on the Linux disk.
- FUSE in the linux brick.
- USB: FAT sticks are read.
- 1024 programs and threads at once, up from 128.
- Background jobs wake Claude Code.
- All of the OS's own tools are written in [Simpler](https://github.com/isene/simpler).
- Two more parts of the chip switch off at rest, saving bits of battery drain.
- frame 0.1.67: a mouse and a keyboard in the list of input devices.
- The test suite has 302 checks. Each release passes all of them.

---

Link to this post: https://isene.org/2026/12/SimpleOS-Milestone.html
