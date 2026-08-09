# Build STLs and preview PNGs for the Catan hex tile tray.
# Modelled on ../Homelab/Makefile: a -D render_mode selector drives the
# single source file into its separate printable parts.

OPENSCAD := /usr/bin/openscad
SRC      := catan_hex_tray.scad

PARTS    := tray coupon tile ring border
STLS     := $(PARTS:%=build/stl/catan_hex_tray_%.stl)
PNGS     := $(PARTS:%=build/png/catan_hex_tray_%.png) build/png/assembly.png

# oblique preview camera (part centred on the origin)
CAM_OBL  := --projection=o --imgsize=1000,800 --camera=0,0,6,55,0,25,240

all: $(STLS)
png: $(PNGS)

build/stl/catan_hex_tray_%.stl: $(SRC) | build/stl
	$(OPENSCAD) -o $@ -D render_mode=\"$*\" $(SRC)

build/png/catan_hex_tray_%.png: $(SRC) | build/png
	$(OPENSCAD) --render -o $@ $(CAM_OBL) -D render_mode=\"$*\" $(SRC)

build/png/assembly.png: $(SRC) | build/png
	$(OPENSCAD) --render -o $@ $(CAM_OBL) -D render_mode=\"assembly\" $(SRC)

build/stl build/png:
	mkdir -p $@

clean:
	rm -rf build/stl build/png

.PHONY: all png clean
