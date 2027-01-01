// Four 69 x 83 alcove tiles (plank lining plus machinery), 24-bit RGB.
// bg_addr addresses typ*5727 + row*69 + col; the registered read lets Vivado
// map this to block RAM (about 18 RAMB36 for 22,908 x 24 bits).
reg [23:0] bg_ram [0:22907];
reg [23:0] bg_tile;
initial begin
`include "level1_bg_tiles.vh"
end
always @(posedge clk) bg_tile <= bg_ram[bg_addr];
