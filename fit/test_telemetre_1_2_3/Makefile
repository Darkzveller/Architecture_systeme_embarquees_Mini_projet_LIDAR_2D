# Quartus / Platform Designer / Nios II - DE10-Lite
# Windows PowerShell/CMD : lancement automatique de l'environnement Nios II.
# Linux / Nios II Command Shell : execution Bash directe.
# Placer ce Makefile a la racine du projet Quartus.
.DEFAULT_GOAL := help
.NOTPARALLEL:

# Le make Windows ne doit jamais evaluer les expressions awk/find/test du
# backend Bash. On delegue les cibles au make Cygwin fourni avec Nios II EDS.
ifeq ($(OS),Windows_NT)
ifneq ($(NIOS_INTERNAL),1)
WINDOWS_FRONTEND := 1
endif
endif

ifeq ($(WINDOWS_FRONTEND),1)
SHELL := cmd.exe
.SHELLFLAGS := /C

# Les valeurs fournies par l'utilisateur passent par l'environnement, pas par
# une ligne de commande imbriquee (les chemins peuvent contenir des espaces).
PASS_VARS := PROJECT REVISION QSYS SOPC SOF OUT_DIR SOFTWARE_DIR APP BSP ELF CABLE JTAG_UART BSP_OPTIONS REQUIRED_MACRO QUARTUS_ROOT NIOS_EDS_ROOT SBT_MAKE TERMINAL_OPTIONS
$(foreach v,$(PASS_VARS),$(if $(filter undefined,$(origin $(v))),,$(eval export $(v))))

WINDOWS_TARGETS := info check check-hardware check-software check-project check-bsp-config check-bsp check-console jtag hardware bsp peripherals verify build program download download-elf terminal run full clean
.PHONY: help $(WINDOWS_TARGETS)

help:
	@echo make info        : affiche les chemins detectes
	@echo make check       : verifie le materiel et le logiciel
	@echo make hardware    : Generate HDL + compilation Quartus complete
	@echo make bsp         : cree/actualise le BSP sans application C
	@echo make peripherals : liste les peripheriques du BSP
	@echo make verify      : recompile et valide les references materielles
	@echo make build       : compile le programme C
	@echo make jtag        : verifie la connexion de la carte
	@echo make program     : charge le SOF existant
	@echo make download    : compile et telecharge le ELF
	@echo make terminal    : ouvre le terminal JTAG
	@echo make run         : build + download + terminal
	@echo make full        : hardware + BSP + C + SOF + ELF + terminal
	@echo make clean       : nettoie les builds logiciels
	@echo Variables optionnelles : PROJECT REVISION QSYS APP BSP CABLE NIOS_EDS_ROOT QUARTUS_ROOT

# Quartus 18.1 : Nios II Command Shell.bat accepte une commande a executer.
# /usr/bin/make execute uniquement ce Makefile Bash. Les Makefile generes
# APP/BSP utilisent SBT_MAKE (make natif fourni avec Nios II, voir ci-dessous).
# Le code de retour est transmis a PowerShell et au make appelant.
# La variable NIOS_INTERNAL est uniquement un garde-fou contre la recursion.
$(WINDOWS_TARGETS):
	@powershell.exe -NoLogo -NoProfile -NonInteractive -Command "$$ErrorActionPreference='Stop'; function ToWin([string]$$p) { if ($$p -match '^/cygdrive/([a-zA-Z])/(.*)$$') { return ($$Matches[1] + ':/' + $$Matches[2]) }; return $$p }; $$dirs=@(); if ($$env:NIOS_EDS_ROOT) { $$dirs+= (ToWin $$env:NIOS_EDS_ROOT) }; if ($$env:QUARTUS_ROOT) { $$dirs+= (Join-Path (Split-Path (ToWin $$env:QUARTUS_ROOT) -Parent) 'nios2eds') }; if ($$env:QUARTUS_ROOTDIR) { $$dirs+= (Join-Path (Split-Path (ToWin $$env:QUARTUS_ROOTDIR) -Parent) 'nios2eds') }; $$tool=Get-Command quartus_sh.exe -ErrorAction SilentlyContinue; if ($$tool) { $$dirs+= (Join-Path (Split-Path (Split-Path (Split-Path $$tool.Source -Parent) -Parent) -Parent) 'nios2eds') }; foreach ($$drive in (Get-PSDrive -PSProvider FileSystem)) { foreach ($$family in @('intelFPGA_lite','intelFPGA','altera_lite','altera')) { foreach ($$version in @('18.1','18.1std','18.1lite')) { $$dirs+= (Join-Path $$drive.Root ($$family+'/'+$$version+'/nios2eds')) } } }; $$launcher=$$null; foreach ($$dir in $$dirs) { if (-not $$dir) { continue }; $$candidate=Join-Path $$dir 'Nios II Command Shell.bat'; if (Test-Path -LiteralPath $$candidate -PathType Leaf) { $$launcher=(Get-Item -LiteralPath $$candidate).FullName; break } }; if (-not $$launcher) { throw 'Nios II EDS 18.1 introuvable. Indiquer NIOS_EDS_ROOT=C:/intelFPGA_lite/18.1/nios2eds' }; $$quartus=Join-Path (Split-Path (Split-Path $$launcher -Parent) -Parent) 'quartus'; if ($$env:QUARTUS_ROOT) { $$quartus=ToWin $$env:QUARTUS_ROOT }; $$quartus=$$quartus.Replace([char]92,[char]47); if ($$quartus -match '^([a-zA-Z]):/(.*)$$') { $$env:QUARTUS_ROOT='/cygdrive/'+$$Matches[1].ToLowerInvariant()+'/'+$$Matches[2] } else { $$env:QUARTUS_ROOT=$$quartus }; foreach ($$name in @('MAKEFLAGS','MFLAGS','MAKEOVERRIDES','MAKELEVEL','MAKE_TERMOUT','MAKE_TERMERR')) { Remove-Item -LiteralPath ('Env:' + $$name) -ErrorAction SilentlyContinue }; Write-Host ('[Nios II] '+$$launcher); & $$launcher '/usr/bin/make' '-f' '$(notdir $(firstword $(MAKEFILE_LIST)))' '$@' 'NIOS_INTERNAL=1'; exit $$LASTEXITCODE"

else
SHELL := /bin/bash
.DEFAULT_GOAL := help
.NOTPARALLEL:

QUARTUS_ROOT ?= $(if $(wildcard /cygdrive/c/intelFPGA_lite/18.1/quartus),/cygdrive/c/intelFPGA_lite/18.1/quartus)
ifneq ($(strip $(QUARTUS_ROOT)),)
export PATH := $(QUARTUS_ROOT)/bin64:$(QUARTUS_ROOT)/bin:$(QUARTUS_ROOT)/sopc_builder/bin:$(PATH)
endif

# Les Makefile generes par Nios II 18.1 utilisent des chemins C:/... dans
# leurs regles. Le make Cygwin les interprete comme des regles statiques
# et echoue avec "target pattern contains no '%'", meme pour clean.
# Le shell Nios II place son make natif 3.81 en tete du PATH : l'utiliser
# pour APP/BSP et conserver $(MAKE) pour les appels a ce Makefile Bash.
SBT_MAKE ?= $(if $(filter Windows_NT,$(OS)),$(shell command -v make),$(MAKE))

# Ne jamais choisir arbitrairement si plusieurs candidats existent.
unique = $(if $(filter 1,$(words $(1))),$(1))
QPF_FILES := $(wildcard *.qpf)
PROJECT ?= $(basename $(call unique,$(QPF_FILES)))
REVISION_CANDIDATES := $(if $(PROJECT),$(sort $(shell awk -F= '/^[[:space:]]*PROJECT_REVISION[[:space:]]*=/ {gsub(/["\r[:space:]]/,"",$$2); print $$2}' "$(PROJECT).qpf" 2>/dev/null)))
REVISION ?= $(if $(REVISION_CANDIDATES),$(call unique,$(REVISION_CANDIDATES)),$(basename $(call unique,$(wildcard *.qsf))))
QSF = $(if $(REVISION),$(REVISION).qsf)
QSYS_FILES := $(wildcard *.qsys)
QSYS ?= $(call unique,$(QSYS_FILES))
SOPC ?= $(if $(QSYS),$(basename $(QSYS)).sopcinfo)
OUT_DETECTED := $(if $(QSF),$(shell awk '/^[[:space:]]*set_global_assignment[[:space:]]+-name[[:space:]]+PROJECT_OUTPUT_DIRECTORY[[:space:]]/ {sub(/^[[:space:]]*set_global_assignment[[:space:]]+-name[[:space:]]+PROJECT_OUTPUT_DIRECTORY[[:space:]]+/,""); sub(/\r$$/,""); gsub(/"/,""); print; exit}' "$(QSF)" 2>/dev/null))
OUT_DIR ?= $(if $(OUT_DETECTED),$(OUT_DETECTED),.)
SOF ?= $(if $(REVISION),$(OUT_DIR)/$(REVISION).sof)

# Detecter les projets SBT existants, sans rendre APP obligatoire pour le BSP.
SOFTWARE_DIR ?= software
BSP_CANDIDATES := $(sort $(patsubst %/settings.bsp,%,$(shell if test -d "$(SOFTWARE_DIR)"; then find "$(SOFTWARE_DIR)" -type f -name settings.bsp -print; fi)))
APP_RAW_CANDIDATES := $(sort $(shell if test -d "$(SOFTWARE_DIR)"; then find "$(SOFTWARE_DIR)" -type f \( -iname makefile -o -name GNUmakefile \) -exec grep -El '^[[:space:]]*(BSP_ROOT_DIR[[:space:]]*[:+?]?=|download-elf[[:space:]]*:)' {} + | sed 's@/[^/]*$$@@'; fi))
# Un BSP possede aussi un Makefile : exclure les dossiers BSP de la liste APP.
# settings.bsp est le marqueur utilise par Nios II SBT.
APP_CANDIDATES := $(filter-out $(BSP_CANDIDATES),$(APP_RAW_CANDIDATES))
# Reprendre le dossier tp_app du Makefile initial si aucun candidat SBT reconnu.
APP_LEGACY := $(if $(wildcard $(SOFTWARE_DIR)/tp_app/Makefile $(SOFTWARE_DIR)/tp_app/makefile $(SOFTWARE_DIR)/tp_app/GNUmakefile),$(SOFTWARE_DIR)/tp_app)
APP ?= $(if $(APP_CANDIDATES),$(call unique,$(APP_CANDIDATES)),$(filter-out $(BSP_CANDIDATES),$(APP_LEGACY)))
# Aucun BSP existant : creer le dossier conventionnel du Makefile initial.
# Plusieurs BSP : demander une selection explicite, sans en ecraser un.
BSP ?= $(if $(BSP_CANDIDATES),$(call unique,$(BSP_CANDIDATES)),$(SOFTWARE_DIR)/tp_bsp)
# ELF facultatif : sinon recherche apres la compilation.
ELF ?=
CABLE ?= USB-Blaster [USB-0]
# Exemple : make run TERMINAL_OPTIONS=--quit-after=5 pour une session bornee.
TERMINAL_OPTIONS ?=
# Optionnel : imposer une UART particuliere. Sinon choix automatique SBT.
JTAG_UART ?=
BSP_OPTIONS ?=
# Optionnel : assertions supplementaires, jamais imposees par defaut.
REQUIRED_MACRO ?=

.PHONY: help info check check-hardware check-software check-project check-bsp-config check-bsp check-console jtag hardware bsp peripherals verify build program download download-elf terminal run full clean

help:
	@echo 'make info       : affiche les chemins detectes'
	@echo 'make check      : verifie le materiel et le logiciel'
	@echo 'make hardware   : genere Qsys et compile Quartus (sans projet C requis)'
	@echo 'make bsp        : cree/actualise le BSP depuis le sopcinfo (sans APP)'
	@echo 'make peripherals: liste les adresses des peripheriques du BSP'
	@echo 'make verify     : recompile le C et valide les references materielles'
	@echo 'make build      : compile C (actualise le BSP si necessaire)'
	@echo 'make jtag       : verifie le cable USB-Blaster / MAX 10'
	@echo 'make program    : charge le SOF existant'
	@echo 'make download   : compile et telecharge le ELF'
	@echo 'make terminal   : ouvre le terminal JTAG (Ctrl+C pour quitter)'
	@echo 'make run        : build + download + terminal'
	@echo 'make full       : hardware + BSP + build + SOF + ELF + terminal'
	@echo 'make clean      : nettoie les builds logiciels uniquement'
	@echo 'En cas de plusieurs projets : PROJECT=nom REVISION=nom QSYS=nom.qsys'
	@echo 'En cas de plusieurs applications/BSP : APP=software/app BSP=software/bsp'

info:
	@printf '%-16s %s\n' 'PROJECT' '$(PROJECT)' 'REVISION' '$(REVISION)' 'QSF' '$(QSF)' 'QSYS' '$(QSYS)' 'SOPC' '$(SOPC)' 'SOF' '$(SOF)' 'APP' '$(APP)' 'BSP' '$(BSP)'
	@printf '%-16s %s\n' 'MAKE pilote' '$(MAKE)' 'MAKE APP/BSP' '$(SBT_MAKE)'
	@printf '%-16s %s\n' 'QPF candidats' '$(QPF_FILES)' 'QSYS candidats' '$(QSYS_FILES)' 'APP candidats' '$(APP_CANDIDATES)' 'BSP candidats' '$(BSP_CANDIDATES)'

check-project:
	@test -n "$(PROJECT)" && test -f "$(PROJECT).qpf" || { echo 'Projet .qpf absent/ambigu : make info, puis PROJECT=nom (sans .qpf)'; exit 1; }
	@test -n "$(REVISION)" && test -f "$(QSF)" || { echo 'Revision .qsf absente/ambigue : make info, puis REVISION=nom'; exit 1; }
	@test -n "$(QSYS)" && test -f "$(QSYS)" || { echo 'Systeme .qsys absent/ambigu : make info, puis QSYS=nom.qsys'; exit 1; }

check-hardware: check-project
	@set -e; for t in qsys-generate quartus_sh; do command -v "$$t" >/dev/null || { echo "Outil absent: $$t"; exit 1; }; done
	@echo 'Configuration materielle OK.'

check-bsp-config:
	@test -n "$(BSP)" || { echo 'Plusieurs BSP detectes : make info, puis BSP=chemin'; exit 1; }
	@test -n "$(SOPC)" && test -s "$(SOPC)" || { echo 'SOPCINFO absent : make hardware ou SOPC=chemin'; exit 1; }
	@command -v nios2-bsp >/dev/null || { echo 'Outil absent: nios2-bsp'; exit 1; }

check-software: check-bsp-config
	@test -n "$(APP)" && { test -f "$(APP)/Makefile" || test -f "$(APP)/makefile" || test -f "$(APP)/GNUmakefile"; } || { echo 'Application absente/ambigue : make info, creer le projet SBT ou indiquer APP=chemin'; exit 1; }
	@command -v nios2-elf-gcc >/dev/null || { echo 'Outil absent: nios2-elf-gcc'; exit 1; }
	@command -v "$(SBT_MAKE)" >/dev/null || { echo 'Make Nios II absent : verifier SBT_MAKE et NIOS_EDS_ROOT'; exit 1; }
	@echo 'Configuration logicielle OK.'

check: check-hardware check-software

hardware: check-hardware
	qsys-generate "$(QSYS)" --synthesis=VHDL
	quartus_sh --flow compile "$(PROJECT)" -c "$(REVISION)"
	@test -s "$(SOF)" || { echo 'SOF absent : verifier OUT_DIR/SOF'; exit 1; }
	@test -s "$(SOPC)" || { echo 'SOPCINFO absent : verifier SOPC'; exit 1; }

bsp: check-bsp-config
	@mkdir -p "$(BSP)"
	@echo "BSP : $(BSP)"
	nios2-bsp hal "$(BSP)" "$(SOPC)" $(if $(strip $(JTAG_UART)),--set hal.stdin "$(JTAG_UART)" --set hal.stdout "$(JTAG_UART)" --set hal.stderr "$(JTAG_UART)") $(BSP_OPTIONS)
	@test -s "$(BSP)/system.h" || { echo 'system.h absent apres generation'; exit 1; }

check-bsp: check-bsp-config
	@if test ! -s "$(BSP)/system.h" || test ! -s "$(BSP)/settings.bsp" || test "$(SOPC)" -nt "$(BSP)/system.h"; then echo 'BSP absent ou plus ancien que le SOPCINFO : actualisation'; $(MAKE) bsp || exit $$?; if test -n "$(APP)" && { test -f "$(APP)/Makefile" || test -f "$(APP)/makefile" || test -f "$(APP)/GNUmakefile"; }; then "$(SBT_MAKE)" -C "$(APP)" clean || exit $$?; fi; fi
	@test -s "$(BSP)/system.h" || { echo 'system.h absent : make bsp'; exit 1; }
	@set -e; for macro in $(REQUIRED_MACRO); do grep -Eq "^#define[[:space:]]+$$macro[[:space:]]+" "$(BSP)/system.h" || { echo "Peripherique requis absent: $$macro"; exit 1; }; done

peripherals: check-bsp
	@echo 'Adresses de base declarees dans system.h (inventaire, pas une liste des besoins) :'
	@awk '$$1=="#define" && $$2 ~ /_BASE$$/ {printf "  %-45s %s\n",$$2,$$3}' "$(BSP)/system.h"

build: check-software check-bsp
	"$(SBT_MAKE)" -C "$(APP)" all
	@set -e; if test -n "$(ELF)"; then test -s "$(ELF)" || { echo 'ELF absent : verifier ELF'; exit 1; }; else shopt -s nullglob; files=("$(APP)"/*.elf); if test "$${#files[@]}" -ne 1 || test ! -s "$${files[0]}"; then echo 'ELF absent/ambigu : indiquer ELF=chemin'; exit 1; fi; printf 'ELF : %s\n' "$${files[0]}"; fi

# La compilation est la verification de reference : elle tient compte des
# includes, macros, conditions #if et symboles effectivement utilises.
verify: check-software peripherals
	"$(SBT_MAKE)" -C "$(APP)" clean
	$(MAKE) build
	@echo 'Compilation C OK : references et symboles resolus par le compilateur/linker.'

jtag:
	@command -v jtagconfig >/dev/null || { echo 'jtagconfig absent'; exit 1; }
	@set -e; out="$$(jtagconfig)"; printf '%s\n' "$$out"; printf '%s\n' "$$out" | grep -Fq '$(CABLE)' || { echo 'USB-Blaster attendu non detecte : verifier CABLE'; exit 1; }; printf '%s\n' "$$out" | grep -Ei '10M50|031050DD' >/dev/null || { echo 'MAX 10 attendu non detecte'; exit 1; }

program: jtag
	@command -v quartus_pgm >/dev/null || { echo 'quartus_pgm absent'; exit 1; }
	@test -n "$(SOF)" && test -s "$(SOF)" || { echo 'SOF absent : make hardware'; exit 1; }
	quartus_pgm -c "$(CABLE)" -m jtag -o "P;$(SOF)"

# Conserver la cible SBT et les verifications System ID / timestamp.
download-elf: check-software jtag
	@command -v nios2-download >/dev/null || { echo 'nios2-download absent'; exit 1; }
	"$(SBT_MAKE)" -C "$(APP)" download-elf DOWNLOAD_CABLE="$(CABLE)"

download: build
	$(MAKE) download-elf

check-console: check-bsp
	@awk '$$1=="#define" && $$2 ~ /^ALT_(STDIN|STDOUT|STDERR)_TYPE$$/ && $$3=="\"altera_avalon_jtag_uart\"" {n++} END {exit n!=3}' "$(BSP)/system.h" || { echo 'Console HAL non configuree en JTAG UART : make bsp JTAG_UART=nom_instance'; exit 1; }

terminal: check-console jtag
	@command -v nios2-terminal >/dev/null || { echo 'nios2-terminal absent'; exit 1; }
	nios2-terminal --cable "$(CABLE)" $(TERMINAL_OPTIONS)

run: download
	$(MAKE) terminal

full: hardware bsp
	$(MAKE) clean
	$(MAKE) build
	$(MAKE) program
	$(MAKE) download-elf
	$(MAKE) terminal

clean: check-software
	"$(SBT_MAKE)" -C "$(APP)" clean
	@if test -f "$(BSP)/Makefile" || test -f "$(BSP)/makefile" || test -f "$(BSP)/GNUmakefile"; then "$(SBT_MAKE)" -C "$(BSP)" clean; fi

endif # WINDOWS_FRONTEND
