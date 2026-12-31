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
localparam YEL_L=120, YEL_R=132, YEL_T=52, YEL_B=112;
localparam GRN_L=296, GRN_R=304, GRN_T=160, GRN_B=224;
localparam FLOW=452, FLOW_R=515, FLOW_Y=338, FLOW_B=356;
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
             rect(xx,yy,w,h,120,16,132,52) ||       // start wall above the gate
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
             rect(xx,yy,w,h,446,356,520,366) ||     // water basin floor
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
// The seesaw plank is a rigid board over x=160..352, pivoting at x=256.
// mag 0..53 is the tilt in pixels at the ends; neg=1 lowers the left end.
// Right-down at full tilt (neg=0, mag=53) reproduces the drawn reference.
function [9:0] seesaw_y;
    input [9:0] xx;
    input [6:0] mag;
    input neg;
    reg [15:0] t;
    reg [23:0] p;
    begin
        t = xx>=10'd256 ? {6'b0,xx-10'd256} : {6'b0,10'd256-xx};
        p = (({17'b0,mag} * t) * 24'd43) >> 12;
        if(neg) seesaw_y = xx>=10'd256 ? 10'd403 - p[9:0] : 10'd403 + p[9:0];
        else    seesaw_y = xx>=10'd256 ? 10'd403 + p[9:0] : 10'd403 - p[9:0];
        if(seesaw_y>10'd456) seesaw_y=10'd456;
    end
endfunction
// Fixed ramps: the ramp from the upper centre ledge and the basin bank that
// also serves as the crate slide down to the bottom floor.
function [9:0] ramp_y;
    input [9:0] xx;
    reg [15:0] d;
    begin
        ramp_y=0; d=0;
        if(xx>=382 && xx<=414) begin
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
