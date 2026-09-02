OPENSCAD := /usr/bin/openscad

NAMES := 1_spring 2_straight 3_curve 4_island_road 5_city_curve \
         6_cloister 7_city_road 8_city_city 9_bridge 10_lake

STLS := $(NAMES:%=build/stl/tile_%.stl)
PNGS := $(NAMES:%=build/png/tile_%.png) $(NAMES:%=build/png/oblique_%.png)

SRC := river_tiles.scad carcassonne_lib.scad

all: $(STLS)
png: $(PNGS) build/png/test_fit.png

# tile index is the leading number of the stem
build/stl/tile_%.stl: $(SRC) | build/stl
	$(OPENSCAD) -o $@ -D tile=$(firstword $(subst _, ,$*)) river_tiles.scad

# top-down orthographic render, comparable with the PDF reference crops
build/png/tile_%.png: $(SRC) | build/png
	$(OPENSCAD) --render -o $@ --projection=o --imgsize=800,800 \
	  --camera=22.5,22.5,0,0,0,0,120 \
	  -D tile=$(firstword $(subst _, ,$*)) river_tiles.scad

# oblique render for relief inspection
build/png/oblique_%.png: $(SRC) | build/png
	$(OPENSCAD) --render -o $@ --imgsize=800,800 \
	  --camera=22.5,22.5,0,55,0,25,130 \
	  -D tile=$(firstword $(subst _, ,$*)) river_tiles.scad

build/png/test_fit.png: test_fit.scad $(SRC) | build/png
	$(OPENSCAD) --render -o $@ --projection=o --imgsize=1600,800 \
	  --camera=180,0,0,0,0,0,420 -D mode=1 test_fit.scad

build/stl build/png:
	mkdir -p $@

clean:
	rm -rf build/stl build/png

.PHONY: all png clean
