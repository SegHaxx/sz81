#!/bin/sh

clang -mmacosx-version-min=11.1 -O2 -framework Cocoa launcher.m -o launcher
if [ -d "$1" ]
then
	id=`security find-identity -v -p codesigning | fgrep ') ' | tail -1 | cut -d'"' -f2`
	if [ -z "$id" ]
	then
		echo "No signing identity available"
		exit 1
	fi
	if [ -e "$1/SZ81.app/Contents/MacOS/SZ81" ]
	then
		app="$1/SZ81.app"
		rm -f "$app/Contents/MacOS/SZ81"
		cp -av launcher "$app/Contents/MacOS/SZ81"
		xattr -rc "$app"
		codesign --force --verify --verbose --sign "$id" "$app"
	fi
	if [ -e "$1/full screen SZ81.app/Contents/MacOS/SZ81" ]
	then
		app="$1/full screen SZ81.app"
		rm -f "$app/Contents/MacOS/SZ81"
		cp -av launcher "$app/Contents/MacOS/SZ81"
		xattr -rc "$app"
		codesign --force --verify --verbose --sign "$id" "$app"
	fi
fi
