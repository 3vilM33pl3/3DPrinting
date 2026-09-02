// Edge-alignment checks for the River tiles.
//   mode = 0 : straight + rotated curve sharing an edge (close-up check)
//   mode = 1 : all 12 tiles in a legal spring-to-lake layout
// Render:  openscad --render -o fit.png -D mode=1 test_fit.scad

use <river_tiles.scad>
include <carcassonne_lib.scad>

mode = 1;

// place design n with rotation a (about tile centre) at grid cell c
module place(n, a, c)
    translate([c.x * tile_size, c.y * tile_size, 0])
        rot_center(a) tile_by_index(n);

if (mode == 0) {
    place(2, 0, [0, 0]);          // straight, river W-E
    place(3, 180, [1, 0]);        // curve rotated: river on W and N
} else {
    // rotations map default edges onto the neighbours; see edge codes in lib.
    place(1,   0, [0,  0]);       // spring, exits S
    place(3,  90, [0, -1]);       // curve -> N,E
    place(2,   0, [1, -1]);       // straight W-E
    place(6,   0, [2, -1]);       // cloister, river W-E
    place(9,   0, [3, -1]);       // bridge, river W-E
    place(7,   0, [4, -1]);       // city+road, river W-E
    place(8,   0, [5, -1]);       // city+city, river W-E
    place(2,   0, [6, -1]);       // straight (second copy)
    place(3, 180, [7, -1]);       // curve -> W,N
    place(4,   0, [7,  0]);       // island+road: river S (from curve below) and W
    place(5,  90, [6,  0]);       // city curve -> river E,N; city S meets city_city
    place(10, 90, [6,  1]);       // lake -> river S
}
