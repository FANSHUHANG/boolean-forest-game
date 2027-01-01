// Workshop backdrop for the level one scene.  The brick wall and timber
// frame remain small combinational patterns; each recessed alcove's plank
// lining and machinery (cogs, tool rack, shelf with pendant lamp, boiler with
// gauge) is a 69 x 83 tile held in block RAM (level1_bg_ram.vh).  Included
// inside forest_view.
//
// Palette (24-bit, fixed):
//   wall    44/3b/33 32/2b/25/1f/1b     timber  7a5734 4d341f 372314 180f0a
//   planks  291e15 35271b 17100b        iron    584f45 847765 3b332c 15100d
//   brass   8c662a cc9e4c 5c3f18        wood    ac7e48 7a5630 4c331c
//   glass   3c6a62 8cd4c4 254542        steel   aaa498 7a766e 46423c

function [23:0] bg_wall;
    input [9:0] bx;
    input [9:0] by;
    reg [7:0] r, g, b;
    reg [4:0] brick;
    reg [3:0] row;
    begin
        if(by < 10'd96) begin r = 8'h44; g = 8'h32; b = 8'h25; end
        else if(by < 10'd288) begin r = 8'h3b; g = 8'h2b; b = 8'h1f; end
        else begin r = 8'h33; g = 8'h25; b = 8'h1b; end
        if(bx[6] ^ by[5]) begin r = r + 8'd3; g = g + 8'd2; b = b + 8'd1; end
        brick = bx[4:0] ^ {by[4], 4'b0};
        row = by[3:0];
        if(brick == 5'd0 || row == 4'd0) begin r = r - 8'd14; g = g - 8'd11; b = b - 8'd8; end
        else if(row == 4'd1) begin r = r + 8'd5; g = g + 8'd3; b = b + 8'd2; end
        else if(row == 4'd15) begin r = r - 8'd5; g = g - 8'd4; b = b - 8'd3; end
        bg_wall = {r, g, b};
    end
endfunction

// Returns {hit, rgb}: timber posts, lintels and sills in front of the wall.
function [24:0] bg_frame;
    input [9:0] bx;
    input [9:0] by;
    reg [6:0] yy;
    reg [9:0] c, adx;
    reg [3:0] u, v;
    reg [23:0] col;
    reg hit;
    begin
        yy = by[6:0];
        c = {bx[9:7], 7'b1000000};
        adx = bx >= c ? bx - c : c - bx;
        hit = 1'b1;
        col = 24'h0;
        if(adx >= 10'd37 && adx <= 10'd44) begin
            u = adx - 10'd37;
            case(u)
                4'd0: col = 24'h180f0a;
                4'd1: col = 24'h7a5734;
                4'd2, 4'd3, 4'd4, 4'd5: col = 24'h4d341f;
                4'd6: col = 24'h372314;
                default: col = 24'h180f0a;
            endcase
            if(by[4:0] == 5'd8 && u >= 4'd2 && u <= 4'd5) col = 24'h9c7848;
        end else if(yy >= 7'd15 && yy <= 7'd24) begin
            v = yy - 7'd15;
            case(v)
                4'd0: col = 24'h180f0a;
                4'd1: col = 24'h7a5734;
                4'd2, 4'd3, 4'd4, 4'd5: col = 24'h4d341f;
                4'd6, 4'd7: col = 24'h372314;
                4'd8: col = 24'h2a1b10;
                default: col = 24'h180f0a;
            endcase
            if(v >= 4'd2 && v <= 4'd7 && bx[4:0] == 5'd0) col = 24'h2a1b10;
            if(bx[4:0] == 5'd16 && v == 4'd3) col = 24'h9c7848;
            if(bx[4:0] == 5'd16 && v == 4'd4) col = 24'h2a1b10;
        end else if(yy >= 7'd113 && yy <= 7'd119) begin
            v = yy - 7'd113;
            case(v)
                4'd0: col = 24'h180f0a;
                4'd1: col = 24'h7a5734;
                4'd2, 4'd3: col = 24'h4d341f;
                4'd4: col = 24'h372314;
                4'd5: col = 24'h2a1b10;
                default: col = 24'h180f0a;
            endcase
            if(v >= 4'd2 && v <= 4'd4 && bx[4:0] == 5'd0) col = 24'h2a1b10;
            if(bx[4:0] == 5'd16 && v == 4'd2) col = 24'h9c7848;
        end else hit = 1'b0;
        bg_frame = {hit, col};
    end
endfunction

// Full backdrop pixel: wall, then timber frame, then the tile read from the
// block RAM for this bay/band.  The stored tile is the anim4=0 frame; the
// pendant lamp's four halo flecks are swapped here when anim4 is high.
function [23:0] bg_px;
    input [9:0] bx;
    input [9:0] by;
    input [23:0] tile_rgb;
    input anim4;
    reg [2:0] bay;
    reg [1:0] band, typ;
    reg [6:0] yy, v;
    reg [9:0] c, ax;
    reg [24:0] fr;
    reg [23:0] col;
    begin
        bay = bx[9:7];
        band = by[8:7];
        yy = by[6:0];
        c = {bay, 7'b1000000};
        ax = bx + 10'd34 - c;
        v = yy - 7'd28;
        col = bg_wall(bx, by);
        fr = bg_frame(bx, by);
        if(fr[24]) col = fr[23:0];
        if(ax <= 10'd68 && yy >= 7'd28 && yy <= 7'd110) begin
            col = tile_rgb;
            typ = bay[1:0] + band;
            if(typ == 2'd2 && anim4 &&
               ((ax == 10'd26 && v == 7'd16) || (ax == 10'd31 && v == 7'd26) ||
                (ax == 10'd39 && v == 7'd24) || (ax == 10'd42 && v == 7'd17)))
                col = 24'hb8863c;
        end
        bg_px = col;
    end
endfunction
