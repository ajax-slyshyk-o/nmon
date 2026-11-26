README for nmon for Linux version 16t on 1 October 2026
=======================================================

Download the nmon program:
o Compiled binaries for various Linux Distro's and AMD64 (X86_64) and Power.
o Plus useful files: source code, Makefile, README, Help output and more.
o https://nmon.sourceforge.io/pmwiki.php?n=Site.Download
 
Download the nmon source code:
o Compiled binaries for various Linux distros and AMD64 (X86_64) and Power.
o Just the source code + Makefile
o https://nmon.sourceforge.io/pmwiki.php?n=Site.CompilingNmon
 
----

On screen the "C" CPU Wide view has been extended from 192 CPU core threads
(virtual CPU) to 256 in four panels.  But modern servers have many more 
CPU core threads and this Wide view does not scale

Added a new feature to scale to 2048 or even more CPU core threads.
This will cover the IBM Power11 E1180 with 256 CPU cores. When running SMT=8
it adds up to 2048 CPU core threads.
New feature is a CPU Busy view with one character per CPU core. So that is
64 CPUs per line.
2048 CPU cores will take 32 lines of screen output.

On screen, type "C" once for the CPU Wide view, then type "C" again for the 
CPU Busy view. A third "C" switches off these views, and so on.
If any nmon users have more than 100 CPU cores (threads), can you send me a
screenshot and let me know if it is working.

In recent years, some distros make use of loop filesystem devices. These can
be found in /proc/diskstats. They are not real filesystems or devices.
Unfortunately, I see some Linux flavours have tens to hundreds of loop
filesystems, which means you can list them all on the screen.
So the new default is to not show them on screen.
If you want to see them, type "O" = uppercase "oh".
On my Laptop running Ubuntu 26 with one SSD, there are 24 loop filesystems!

To reduce CPU cycles, in the original nmon it used the rewind() function to
reset the file pointer back to the start of the file. nmon rereads many files in
/proc to extract the stats. The alternative is closing the file and reopening
it each time.  Unfortunately, we hit two problems where rewind() failed and the
stats could not be reread.  nmon now opens and closes all the files every
time. On a GHz machine, that is so fast you will not notice it.

On screen, "Welcome view" and the "r" Resource view" improved.
Linux distros are more consistent in the content of "/etc/os-release".
In 2026, they all seem to have a line starting with PRETTY_NAME, which details
the operating system name and its version.
However, the lines in the "os-release" file are often in different orders!
Also removed the use of /etc/lsb_release or the lsb_release command
as the /etc/os-release file supplies everything we need.

Removed the compile-time #ifdef definitions for the OS name like RHEL, SLES,
Ubuntu, etc. have been removed.
So no more heuristic code trying to work around Linux Distro differences.

nmon -h = Help output
Improved to fit in the 80 columns of a regular terminal.
At the end are links to the nmon YouTube Playlists.
The download includes the nmomn-h in text and .PDF formats.

Remove the "rrdtool" format output.
It was a useful tool when nmon for Linux was released in 2009
Performance tools have moved on since then.
I wasn't sure it even worked and haven't tested it in the last 10 years.
The cleanup simplifies the code and removes ~131 lines.

Added 32-bit support for the bootime calculation.
If you are running on a 32-bit CPU set in the Makefile "-D CPU32BIT"
nmon is used on old server service processes and controllers.

nmon support NVIDIA_GPU that IBM Power System in Power8 and Ppower9 days.
You have to compile that in with a Makefile change. Look for "gpu".
You will need to have installed the NVIDIA libraries.
I have no idea if this works on AMD64 (X86_64) servers.

----
A big thanks to people making suggestions and offering patches.
I know that nmon is not perfect.
Please report problems or ideas on https://sourceforge.net/projects/nmon/
or email me at nigelargriffiths@hotmail.com

----
For more nmon details, see the nmon YouTube videos from Mr nmon.

nmon for Linux YouTube Playlist
https://www.youtube.com/playlist?list=PLKQlFnmiWVyc89mDmaMoouao8CZcTp8YP

nmon Advanced Topics YouTube Playlist
https://www.youtube.com/playlist?list=PLKQlFnmiWVyc_Dsr-3JTIEuexjdpKc-Bk

nmon for AIX YouTube Playlist
https://www.youtube.com/playlist?list=PLKQlFnmiWVyf3xWPDB-PxUYibVOcNkbml


More from Nigel Griffiths on Power systems, AIX, Linux, Performance monitoring
and the nmon new-age replacement called njmon.
https://www.youtube.com/@nigelargriffiths
