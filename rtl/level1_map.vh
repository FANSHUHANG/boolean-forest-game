// Forest temple coordinates. All boxes use half-open pixel intervals.
// Included by raster, view and physics. The first four gems belong to fire.
localparam [2:0] READY=1, PLAY=2, DEAD=3, WIN=4, LOST=5, HOLD=7;
localparam [1:0] DRY=0, FIRE=1, WATER=2;
localparam FLOOR=456, MID=224, L2Y=92;
localparam ELEV_X=490, ELEV_W=30, ELEV_H=8, ELEV_TOP=224, ELEV_LOW=334;
localparam PADY_L=161, PADY_R=181, PADG_L=323, PADG_R=342;
localparam DOOR_Y=373, RED_DOOR=27, BLUE_DOOR=70, DOOR_W=28;
localparam BOX_W=24, BOX_H=48, BOX_HOME_X=58, BOX_HOME_Y=176;
localparam LEVER=466, LEVER_W=22;
localparam RED_X=80, BLUE_X=38, SPAWN_Y=96;
localparam GRN_L=296, GRN_R=304, GRN_T=160, GRN_B=224;
localparam FLOW=452, FLOW_R=524, FLOW_Y=338, FLOW_B=356;
localparam LAVA_L=538, LAVA_R=583, PIT_L=516, PIT_R=583;
localparam HOLE_L=412, HOLE_R=460;
localparam SLAB_L=390, SLAB_T=168, SLAB_R=412, SLAB_B=176;
function rect;
    input [10:0] x0,y0,w,h,l,t,r,b;
    begin rect=x0<r && x0+w>l && y0<b && y0+h>t; end
endfunction
// Static terrain: outer frame plus every ledge, pillar, bank and stair.
function rock;
    input [10:0] xx,yy,w,h;
    begin
        rock=xx<16 || xx+w>624 || yy<16 || yy+h>FLOOR ||
             rect(xx,yy,w,h,16,112,148,128) ||      // start ledge
             rect(xx,yy,w,h,120,16,132,52) ||       // pillar hanging over the start ledge
             rect(xx,yy,w,h,SLAB_L,SLAB_T,SLAB_R,SLAB_B) || // step to the centre ramp
             rect(xx,yy,w,h,16,224,HOLE_L,240) ||   // middle floor, left of the hatch
             rect(xx,yy,w,h,HOLE_R,224,488,240) ||  // slab above the basin
             rect(xx,yy,w,h,522,224,596,240) ||     // middle floor, right of the shaft
             rect(xx,yy,w,h,296,92,374,110) ||      // upper centre ledge
             rect(xx,yy,w,h,296,110,304,160) ||     // pillar above the green gate
             rect(xx,yy,w,h,536,92,620,108) ||      // upper right ledge
             rect(xx,yy,w,h,426,136,466,144) ||     // steps to the upper right ledge
             rect(xx,yy,w,h,478,104,514,112) ||
             rect(xx,yy,w,h,524,236,532,372) ||     // shaft column down to the pool
             rect(xx,yy,w,h,446,356,532,372) ||     // water basin floor, joined to the column
             rect(xx,yy,w,h,512,372,556,388) ||     // shelf under the column
             rect(xx,yy,w,h,576,306,620,324) ||     // right shelf
             rect(xx,yy,w,h,608,391,624,412) ||     // lower right diagonal wall
             rect(xx,yy,w,h,602,412,624,426) ||
             rect(xx,yy,w,h,596,426,624,441) ||
             rect(xx,yy,w,h,590,441,624,456) ||
             rect(xx,yy,w,h,16,373,120,391) ||      // door ledge
             rect(xx,yy,w,h,112,336,120,373) ||     // pillar beside the blue door
             rect(xx,yy,w,h,16,391,56,403) ||       // bottom-left diagonal wall
             rect(xx,yy,w,h,16,403,48,415) ||
             rect(xx,yy,w,h,16,415,32,435) ||
             rect(xx,yy,w,h,16,435,24,456);
    end
endfunction
function [1:0] liquid;
    input [10:0] xx,foot,w;
    begin
        liquid=DRY;
        if(foot==MID && xx<LAVA_R && xx+w>LAVA_L) liquid=FIRE;
        if(foot==FLOOR && xx<PIT_R && xx+w>PIT_L) liquid=FIRE;
        if(foot==FLOW_B && xx<FLOW_R && xx+w>FLOW) liquid=WATER;
    end
endfunction
// The seesaw plank is a rigid 192 px board pivoting at (256,403). tilt_mag
// 0..53 is the drop in pixels at the ends and tilt_neg=1 lowers the left
// end. Because the board keeps its length while it swings, the horizontal
// half-span (sw_h) shrinks and the slope (sw_tan, Q8) steepens with the
// tilt; the two tables hold the 19 tilt steps the mechanism cycles through
// (0,3,...,51,53). Right-down at full tilt (mag 53, neg 0) reproduces the
// drawn reference: the tips sit at (176,350) and (336,456).
function [6:0] sw_h;
    input [6:0] mag;
    case(mag)
        7'd0,7'd3,7'd6,7'd9: sw_h=7'd96;
        7'd12,7'd15: sw_h=7'd95;
        7'd18,7'd21: sw_h=7'd94;
        7'd24: sw_h=7'd93;
        7'd27: sw_h=7'd92;
        7'd30: sw_h=7'd91;
        7'd33: sw_h=7'd90;
        7'd36: sw_h=7'd89;
        7'd39: sw_h=7'd88;
        7'd42: sw_h=7'd86;
        7'd45: sw_h=7'd85;
        7'd48: sw_h=7'd83;
        7'd51: sw_h=7'd81;
        default: sw_h=7'd80;
    endcase
endfunction
function [8:0] sw_tan;
    input [6:0] mag;
    case(mag)
        7'd0: sw_tan=9'd0;
        7'd3: sw_tan=9'd8;
        7'd6: sw_tan=9'd16;
        7'd9: sw_tan=9'd24;
        7'd12: sw_tan=9'd32;
        7'd15: sw_tan=9'd40;
        7'd18: sw_tan=9'd49;
        7'd21: sw_tan=9'd57;
        7'd24: sw_tan=9'd66;
        7'd27: sw_tan=9'd75;
        7'd30: sw_tan=9'd84;
        7'd33: sw_tan=9'd94;
        7'd36: sw_tan=9'd104;
        7'd39: sw_tan=9'd113;
        7'd42: sw_tan=9'd125;
        7'd45: sw_tan=9'd136;
        7'd48: sw_tan=9'd148;
        7'd51: sw_tan=9'd161;
        default: sw_tan=9'd170;
    endcase
endfunction
// Surface height of the board at column xx; 0 when xx is off the board.
function [9:0] seesaw_y;
    input [9:0] xx;
    input [6:0] mag;
    input neg;
    reg [9:0] t;
    reg [6:0] h;
    reg [8:0] tq;
    reg [9:0] p;
    begin
        h = sw_h(mag); tq = sw_tan(mag);
        t = xx>=10'd256 ? xx-10'd256 : 10'd256-xx;
        p = (({1'b0,t} * {1'b0,tq}) + 15'd128) >> 8;
        if(xx<10'd160 || xx>10'd352 || t>{3'b0,h}) seesaw_y=10'd0;
        else if(neg) seesaw_y=xx>=10'd256 ? 10'd403-p : 10'd403+p;
        else         seesaw_y=xx>=10'd256 ? 10'd403+p : 10'd403-p;
    end
endfunction
// Fixed ramps: the ramp from the upper centre ledge and the basin bank that
// also serves as the crate slide down to the bottom floor.
function [9:0] ramp_y;
    input [9:0] xx;
    reg [15:0] d;
    begin
        ramp_y=0; d=0;
        if(xx>=382 && xx<=406) begin
            ramp_y=92+(((({6'b0,xx}-16'd382))*16'd5)>>2);
        end else if(xx>=420 && xx<=452) begin
            ramp_y=356+(((16'd452-{6'b0,xx})*16'd23)>>4);
        end
    end
endfunction
function [9:0] gem_x;
    input [2:0] i;
    case(i)
        0:gem_x=331; 1:gem_x=574; 2:gem_x=185; 3:gem_x=552;
        4:gem_x=597; 5:gem_x=424; 6:gem_x=421; default:gem_x=84;
    endcase
endfunction
function [9:0] gem_y;
    input [2:0] i;
    case(i)
        0:gem_y=61; 1:gem_y=189; 2:gem_y=327; 3:gem_y=330;
        4:gem_y=61; 5:gem_y=192; 6:gem_y=345; default:gem_y=424;
    endcase
endfunction
function at_door;
    input [9:0] xx; input [8:0] yy; input [9:0] dx;
    begin at_door=yy+16==DOOR_Y && xx+8>=dx && xx+8<dx+DOOR_W; end
endfunction
