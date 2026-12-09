#!/bin/sh
# copia o projeto (sem .godot e sem exports) pra pasta persistente do projeto
cd /home/user/tg && tar --exclude=./.godot --exclude=./export -cf - . | (mkdir -p /mnt/project-files/truco/godot && cd /mnt/project-files/truco/godot && tar -xf -)
