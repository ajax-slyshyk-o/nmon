# NOTE: link the curent working copy of the code to lmon.c for compiling
CFLAGS=-g -O4 -Wall -lm
LDFLAGS=-lncurses
FILE=lmon.c

VERSION=16t

HW=$(shell uname -m | sed 's/ppc64le/POWER/' | sed 's/x86_64/X86/')

OSNAME=$(shell grep ^NAME /etc/os-release | sed 's/NAME=//' | sed 's/Red Hat Enterprise Linux Server/RHEL/' | sed 's/Red Hat Enterprise Linux Workstation/RHEL/' | sed 's/Red Hat Enterprise Linux/RHEL/' | sed 's/CentOS Linux/CentOS/g' | sed 's/Fedora Linux/Fedora/g' | sed 's/Debian GNU\/Linux/Debian/g' | sed 's/Oracle Linux Server/OracleLinux/g' | sed 's/ //g' | sed 's/"//g' )

OSVERSION=$(shell grep ^VERSION_ID /etc/os-release | sed 's/^VERSION_ID=//g' | sed 's/\./\t/g' | sed 's/"//g' | cut --fields=1 )

BINARY=nmon_$(HW)_$(OSNAME)$(OSVERSION)_$(VERSION)

nmon:
	rm -f lmon.c
	cp nmon$(VERSION).c lmon.c
	cc $(FILE) -o $(BINARY) $(CFLAGS) $(LDFLAGS) -D $(HW) -D $(OSNAME)$(OSVERSION) 

mainframe:
	rm -f $(FILE)
	cp nmon$(VERSION).c $(FILE)
	cc $(FILE) -o $(BINARY) $(CFLAGS) $(LDFLAGS) -D $(HW) -D $(OSNAME)$(OSVERSION) -D MAINFRAME

gpu:
	cc $(FILE) -o $(BINARY)_gpu $(CFLAGS) $(LDFLAGS) -D $(HW) -D $(OSNAME)$(OSVERSION) -D NVIDIA_GPU /usr/lib64/libnvidia-ml.so

list:
	@echo HW $(HW) 
	@echo osname $(OSNAME) 
	@echo osversion $(OSVERSION) 
	@echo binary $(BINARY) 

diff:
	diff ../nmon/nmon16s.c nmon16t.c >nmon_linux_16s_16t.diff 

help:
	./$(BINARY) -h >nmon16t_linux_help.txt

man:
	man nmon | col -b >nmon_linux_manual.txt

tar:
	tar cvf nmon16t_code_binaries.tar Makefile nmon16t.c nmon_POWER_RHEL8_16t nmon_POWER_RHEL9_16t nmon_POWER_SLES12_16t nmon_POWER_SLES15_16t nmon_X86_CentOS7_16t nmon_X86_Debian13_16t nmon_X86_Fedora44_16t nmon_X86_OracleLinux10_16t nmon_X86_RHEL7_16t nmon_X86_RHEL8_16t nmon_X86_RHEL9_16t nmon_X86_SLES15_16t nmon_X86_Ubuntu24_16t nmon_X86_Ubuntu26_16t nmon16t_README.pdf nmon16t_README.txt nmon16t_linux_help.pdf nmon16t_linux_help.txt nmon_linux_16s_16t.diff CPU_Wide_and_Map_v2.png
	gzip nmon16t_code_binaries.tar 

zip: 
	zip nmon16t_code_binaries.zip Makefile nmon16t.c nmon_POWER_RHEL8_16t nmon_POWER_RHEL9_16t nmon_POWER_SLES12_16t nmon_POWER_SLES15_16t nmon_X86_CentOS7_16t nmon_X86_Debian13_16t nmon_X86_Fedora44_16t nmon_X86_OracleLinux10_16t nmon_X86_RHEL7_16t nmon_X86_RHEL8_16t nmon_X86_RHEL9_16t nmon_X86_SLES15_16t nmon_X86_Ubuntu24_16t nmon_X86_Ubuntu26_16t nmon16t_README.pdf nmon16t_README.txt nmon16t_linux_help.pdf nmon16t_linux_help.txt nmon_linux_16s_16t.diff CPU_Wide_and_Map_v2.png


