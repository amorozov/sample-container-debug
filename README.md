# Problems with debugging containerized applications.

This tiny project demonstrates a problem with debugging applications inside containers using debug sidecars,
particularly run with [podman](https://podman.io/).

The project consists of:

* [sample-daemon.c](./sample-daemon.c) - a tiny hello-world-like program which prints "Hello world" in an endless
    loop, with 10 seconds pauses between cycles.
* [Dockerfile](./Dockerfile) - it allows to build a small "app" image for the daemon (<9Mb siz4), presumably for
    production, and its "debug" counterpart, with tools and components needed to run debugger on the production
    daemon. An intermediate "build-stage" image is prepared during a build
* [CMakeLists.txt](./CMakeLists.txt) - sample-daemon build instructions

## Usage.

I use [Buildah](https://buildah.io/) to build the images and [Podman](https://podman.io) to run the containers.

To build both containers one needs to execute these commands (as a user, not root):

```sh
> buildah build --layers --cache-from dev-cache --target app -t app:latest
> buildah build --layers --cache-from dev-cache --target debug -t debug:latest
```

Now one can run the container with "app" image, it begins to print "hello world #<n>" messages every 10 seconds:

```sh
> podman run -it --rm --name sample-daemon  app:latest
Hello world #0
Hello world #1
Hello world #2
Hello world #3
Hello world #4
...
```

The resulting debug binary can be debugged normally:
```sh
> podman run -it --rm --name sample-daemon-debug debug:latest
/ # gdb /app/sample-daemon 
GNU gdb (GDB) 16.3
Copyright (C) 2024 Free Software Foundation, Inc.
License GPLv3+: GNU GPL version 3 or later <http://gnu.org/licenses/gpl.html>
...
Type "apropos word" to search for commands related to "word"...
Reading symbols from /app/sample-daemon...
Reading symbols from /usr/lib/debug/app/sample-daemon.debug...
(gdb) l main
1       #include <stdio.h>
2       #include <unistd.h>
3
4       int main(void) {
5               for(unsigned n=0;;++n) {
6                       printf("Hello world #%d\n", n);
7                       sleep(10);
8               }
9               return 0;
10      }
(gdb) r
Starting program: /app/sample-daemon 
warning: Error disabling address space randomization: Function not implemented
Hello world #0
Hello world #1
...
```

The "debug" container can also be used as a sidecar to attach to a running
"app" container:

```sh
> podman run -d -it --rm --name sample-daemon  app:latest
24fedcef68d245599b0c2ffd179dff7ff69a492fe47a1cce5d45cddbd38d6fbf
> / # ps a
    PID TTY      STAT   TIME COMMAND
      1 pts/0    Ss+    0:00 /app/sample-daemon
      2 pts/0    Ss     0:00 /bin/sh
      3 pts/0    R+     0:00 ps a
/ # gdb -p 1 /app/sample-daemon
GNU gdb (GDB) 16.3
Copyright (C) 2024 Free Software Foundation, Inc.
License GPLv3+: GNU GPL version 3 or later <http://gnu.org/licenses/gpl.html>
...
Reading symbols from /app/sample-daemon...
Reading symbols from /usr/lib/debug/app/sample-daemon.debug...
Attaching to program: /app/sample-daemon, process 1
Error while mapping shared library sections:
Could not open `target:/lib/ld-musl-x86_64.so.1' as an executable file: I/O error

warning: Unable to find dynamic linker breakpoint function.
GDB will be unable to debug shared library initializers
and track explicitly loaded dynamic code.
0x00007f4f6c15def4 in ?? ()
(gdb) l main
1       #include <stdio.h>
2       #include <unistd.h>
3
4       int main(void) {
5               for(unsigned n=0;;++n) {
6                       printf("Hello world #%d\n", n);
7                       sleep(10);
8               }
9               return 0;
10      }
(gdb) b sample-daemon.c:6
Breakpoint 1 at 0x55fd2bbb6060: file /src/sample-daemon.c, line 6.
(gdb) c
Continuing.

Breakpoint 1, main () at /src/sample-daemon.c:6
6                       printf("Hello world #%d\n", n);
(gdb) 
```

If you can't attach gdb to the existing process make sure
[kernel.yama.ptrace_scope=0](https://stackoverflow.com/q/45171339/3159253) **in the host**.