Name:           sz81
Version:        2.3.12
Release:        a0
Summary:        Sinclair ZX80 and ZX81 emulator
License:        GPL-2.0-or-later
Group:          System/Emulators/Other
URL:            https://sourceforge.net
Source0:        %{name}-%{version}.tar.gz
BuildRequires:  gcc
BuildRequires:  gcc-c++
BuildRequires:  glibc-devel
BuildRequires:  libSDL-devel
#BuildRequires:  libSDL_sound
BuildRequires:  make
BuildRequires:  pkgconfig

%description
sz81 is a Sinclair ZX80 and ZX81 emulator based upon Russell Marks's z81,
using SDL for graphics, sound, and input. It supports ZX80/ZX81 hardware
emulation, virtual on-screen keyboards, hi-res graphics, and tape loading.

%package games
Summary:        Bundled games and programs for sz81
Group:          Amusements/Games/Other
Requires:       %{name} = %{version}-%{release}
BuildArch:      noarch

%description games
Optional collection of games, demos, and programs from the games-etc
directory for use with the sz81 Sinclair ZX80/ZX81 emulator.

%prep
%setup -q

%build
export CFLAGS="%{optflags}"
%make_build \
    PREFIX=%{_prefix} \
    BINDIR=%{_bindir} \
    DOCDIR=%{_docdir}/%{name} \
    PACKAGE_DATA_DIR=%{_datadir}/%{name}

%install
make install \
    PREFIX=%{_prefix} \
    BINDIR=%{buildroot}%{_bindir} \
    DOCDIR=%{buildroot}%{_docdir}/%{name} \
    PACKAGE_DATA_DIR=%{buildroot}%{_datadir}/%{name}
rm -f %{buildroot}%{_docdir}/%{name}/COPYING

# Install bundled games-etc directory into /usr/share/sz81/games-etc (for sz81-games subpackage)
mkdir -p %{buildroot}%{_datadir}/%{name}/games-etc
if [ -d games-etc ]; then
    cp -a games-etc/. %{buildroot}%{_datadir}/%{name}/games-etc/
fi

# Generate and install sz81(1) man page
mkdir -p %{buildroot}%{_mandir}/man1
cat << 'EOF' > %{buildroot}%{_mandir}/man1/sz81.1
.TH SZ81 1 "December 2026" "sz81 2.3.12" "User Commands"
.SH NAME
sz81 \- Sinclair ZX80 and ZX81 emulator
.SH SYNOPSIS
.B sz81
[\fB\-bfhnBENLSRW\fR]
[\fB\-XRESxYRES\fR]
[\fIfilename.{o|p|80|81}\fR]
.SH DESCRIPTION
.B sz81
is a Sinclair ZX80 and ZX81 emulator based upon Russell Marks's z81,
using SDL for graphics, sound, and input.
.SH OPTIONS
.TP
.B \-b
Use a big screen for display.
.TP
.B \-f
Run the program fullscreen.
.TP
.B \-h
Display usage help and exit.
.TP
.BI \-B addr
Beginning of region to disassemble.
.TP
.BI \-E addr
End of region to disassemble.
.TP
.B \-N
Do not autorun (NXTLIN=0).
.TP
.B \-L
Disable LOAD hook.
.TP
.B \-S
Disable SAVE hook.
.TP
.B \-R
Enable reading from shared memory.
.TP
.B \-W
Enable writing to shared memory.
.TP
.BI \- XRES x YRES
Set screen resolution, e.g. \fB\-800x600\fR.
.SH FILES
.TP
.I /usr/share/sz81/
ROM images, font bitmaps, and emulator resource files.
.TP
.I /usr/share/sz81/games-etc/
Optional bundled ZX80/ZX81 software (provided by the \fBsz81-games\fR package).
.SH AUTHORS
z81 2.1 \(co 1994\-2004 Ian Collier and Russell Marks.
.br
sz81 2.3.12 (unofficial, see NEWS) \(co 2007\-2011 Thunor and Chris Young.
.SH LICENSE
GNU General Public License version 2 or later (GPL\-2.0\-or\-later).
EOF

%files
%license COPYING
%doc AUTHORS ChangeLog NEWS README
%{_bindir}/sz81
%{_mandir}/man1/sz81.1*
%{_datadir}/%{name}/
%exclude %{_datadir}/%{name}/games-etc

%files games
%dir %{_datadir}/%{name}
%{_datadir}/%{name}/games-etc/

%changelog
* Sun Dec 27 2026 Barry Nelson <barry.nelson@amobiledevice.com> - 2.3.12-a0
- Initial openSUSE OBS package for sz81 2.3.12
- Add sz81(1) man page
- Split games-etc into optional sz81-games subpackage
