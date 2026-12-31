// Pixel art for the forest temple. Raster and movement share the same solids.
module forest_view(input [9:0] x,y,ax,input [8:0] ay,input [9:0] bx,input [8:0] by,
    input [1:0] face,ma,mb,input [5:0] anim,input [9:0] box_x,input [8:0] box_y,
    input [8:0] elev_y,input [6:0] tilt_mag,input tilt_neg,
    input gate_green_closed,
    input yellow_pad,green_pad,input elev_up,input red_ok,blue_ok,input [7:0] gems,
    input [6:0] seconds,input [2:0] state,output reg [23:0] rgb);
    `include "level1_map.vh"
    wire [9:0] rx=x-ax,ry=y-ay,wx=x-bx,wy=y-by;
    wire [23:0] red,blue;
    temple_sprite r(rx[3:0],ry[3:0],1'b0,face[0],ma,anim[3],red);
    temple_sprite b(wx[3:0],wy[3:0],1'b1,face[1],mb,anim[3],blue);
    wire [4:0] brick=x[4:0]^{y[4],4'b0};
    wire [3:0] row=y[3:0];
    wire [6:0] arch=x[6:0]<64 ? 63-x[6:0] : x[6:0]-64;
    wire [6:0] arch_y=y[6:0];
    wire [3:0] wave=x[3:0]+{anim[4:3],2'b00};
    wire [9:0] vine=x[6:0]-(y[6] ? 28 : 88);
    wire [5:0] leaf_h=y[5:0];
    wire [9:0] leaf_x=vine+(leaf_h[3] ? 1 : 0);
    wire [4:0] block_u=x[4:0]^{y[3],4'b0};
    // The centre ramp is sampled at the same body-centre column as physics.
    // The basin bank stops at the water slab's left face (x=446) so the plank
    // butts against the slab instead of painting across it.
    wire [9:0] rtop=(x>=10'd374 && x<=10'd398) ? ramp_y(x+10'd8) :
                     (x>=10'd416 && x<10'd446) ? ramp_y(x) : 10'd0;
    wire [9:0] sboard=(x>=10'd160 && x<=10'd352) ? seesaw_y(x,tilt_mag,tilt_neg) : 10'd0;
    wire [9:0] ry_s=sboard!=10'd0 ? sboard : rtop;
    wire ry_on=sboard!=10'd0 || rtop!=10'd0;
    // Wider plank on the ledge ramp; the seesaw and basin bank stay thin.
    wire [4:0] ry_h=(sboard!=10'd0 || x>=10'd410) ? 5'd8 : 5'd13;
    wire lava_mid=x>=LAVA_L && x<LAVA_R && y>=MID && y<MID+8;
    wire lava_pit=x>=PIT_L && x<PIT_R && y>=FLOOR && y<FLOOR+12;
    wire water_pool=x>=FLOW && x<FLOW_R && y>=FLOW_Y && y<FLOW_B;
    wire wet=x>=64;
    wire [9:0] door_x=wet ? BLUE_DOOR : RED_DOOR;
    wire [9:0] q=x-door_x;
    wire in_door=(y>=308 && y<DOOR_Y) &&
                 ((!wet && x>=RED_DOOR && x<RED_DOOR+DOOR_W) ||
                  (wet && x>=BLUE_DOOR && x<BLUE_DOOR+DOOR_W));
    wire [23:0] accent=wet ? 24'h69e8ff : 24'hff6638;
    wire [9:0] dist_x=q<14 ? 14-q : q-14;
    wire [9:0] dy_door=y-308;
    wire [9:0] bu=x-box_x,bv=y-box_y;
    wire [6:0] minute=seconds>=60 ? seconds-60 : seconds;
    wire [3:0] tens=minute>=50 ? 5 : minute>=40 ? 4 : minute>=30 ? 3 :
                    minute>=20 ? 2 : minute>=10 ? 1 : 0;
    wire [3:0] digit=x<302 ? 0 : x<320 ? seconds>=60 : x<341 ? tens : minute-tens*10;
    wire [9:0] tx=x<302 ? x-284 : x<320 ? x-302 : x<341 ? x-326 : x-343;
    function [14:0] num;
        input [3:0] n;
        case(n)
            0:num=15'b111_101_101_101_111; 1:num=15'b010_110_010_010_111;
            2:num=15'b111_001_111_100_111; 3:num=15'b111_001_111_001_111;
            4:num=15'b101_101_111_001_001; 5:num=15'b111_100_111_001_111;
            6:num=15'b111_100_111_101_111; 7:num=15'b111_001_010_010_010;
            8:num=15'b111_101_111_101_111; default:num=15'b111_101_111_001_111;
        endcase
    endfunction
    wire [14:0] bits=num(digit);
    // Compact 5x7 lettering for status and keyboard hints.
    function [34:0] font;
        input [7:0] c;
        case(c)
        "A":font=35'b01110_10001_10001_11111_10001_10001_10001;
        "D":font=35'b11110_10001_10001_10001_10001_10001_11110;
        "E":font=35'b11111_10000_10000_11110_10000_10000_11111;
        "I":font=35'b11111_00100_00100_00100_00100_00100_11111;
        "L":font=35'b10000_10000_10000_10000_10000_10000_11111;
        "N":font=35'b10001_10001_10001_10101_10011_10011_10001;
        "O":font=35'b01110_10001_10001_10001_10001_10001_01110;
        "P":font=35'b11110_10001_10001_11110_10000_10000_10000;
        "R":font=35'b11110_10001_10001_11110_10100_10010_10001;
        "S":font=35'b01111_10000_10000_01110_00001_00001_11110;
        "T":font=35'b11111_00100_00100_00100_00100_00100_00100;
        "U":font=35'b10001_10001_10001_10001_10001_10001_01110;
        "W":font=35'b10001_10001_10001_10101_10101_10101_01010;
        "Y":font=35'b10001_10001_01010_00100_00100_00100_00100;
        "<":font=35'b00000_00100_01000_11111_01000_00100_00000;
        ">":font=35'b00000_00100_00010_11111_00010_00100_00000;
        "^":font=35'b00000_00100_01110_10101_00100_00100_00000;
        default:font=0;
        endcase
    endfunction
    wire hint_top=y>=32 && y<46;
    wire hint_bot=y>=58 && y<72;
    wire hints=hint_top || hint_bot;
    wire [39:0] msg=hints ? (hint_top ? "< ^ >" : "A W D") :
        state==DEAD ? "     " : state==HOLD ? "PAUSE" : state==WIN ? " WIN " : state==LOST ? "LOST " : "READY";
    wire [9:0] fx=hints ? x-160 : x-282;
    wire [9:0] fy=hints ? (hint_top ? y-32 : y-58) : y-160;
    wire [9:0] legw=x>=256 ? x-256 : 256-x;
    wire [16:0] lg=legw*10'd589;
    wire [9:0] legy=10'd410+lg[16:8];
    wire aframe=x>=234 && x<=278 && y>=410 && y<FLOOR && y>=legy && y<legy+6;
    wire [9:0] bdx=x>=256 ? x-256 : 256-x;
    wire [9:0] bdy=y>=402 ? y-402 : 402-y;
    wire [19:0] bd2=({10'b0,bdx}*{10'b0,bdx})+({10'b0,bdy}*{10'b0,bdy});
    wire ball=bd2<=20'd81;
    wire [34:0] ch=font(msg[39-fx[6:4]*8 -: 8]);
    integer i;
    reg [9:0] gx,gy;
    reg [23:0] gem;
    always @* begin
        // Recessed masonry and distant arches, kept darker than walkways.
        rgb=y<96 ? 24'h36381d : y<288 ? 24'h2c3019 : 24'h272a17;
        if(x[6]^y[5]) rgb=rgb+24'h030301;
        if(arch<38 && arch_y>23 && arch_y+14>arch && arch_y<114)
            rgb=arch>32 || arch_y<30 || arch_y+6<arch ? 24'h3d4024 : 24'h222513;
        if(brick==0 || row==0) rgb=rgb-24'h090905;
        else if(row==1) rgb=rgb+24'h030302;
        if((x[6:0]==33 && y[5:0]==43) || (x[7:0]==88 && y[6:0]==54))
            rgb=anim[4] ? 24'hfff195 : 24'h988850;
        if((x[8]^y[7]) && leaf_h<30) begin
            if(leaf_x<2) rgb=24'h476735;
            if(leaf_h[3:0]>=4 && leaf_h[3:0]<9 && leaf_x>=2 && leaf_x<8 &&
               leaf_x+leaf_h[3:0]>=8 && leaf_x+leaf_h[3:0]<13)
                rgb=leaf_h[1] ? 24'h77a645 : 24'h50752d;
        end
        if(rock(x,y,1,1)) begin
            rgb=(x[5]^y[4]) ? 24'h897045 : 24'h967c50;
            if(row[2:0]==0 || block_u==0) rgb=24'h58462d;
            else if(row[2:0]==1 || block_u==1) rgb=24'hb69a60;
            else if(block_u==6 && row[2:0]==5) rgb=24'h6f5939;
            if(x<16 || x>=624 || y<16 || y>=FLOOR) rgb=brick==0 || row==0 ? 24'h312a1e : 24'h645335;
            if(!rock(x,y-1,1,1)) rgb=24'hf8d482;
            else if(!rock(x,y-3,1,1)) rgb=24'hcaa463;
            else if(!rock(x,y+1,1,1)) rgb=24'h161a10;
            else if(!rock(x,y+3,1,1)) rgb=24'h503b29;
        end
        // Ramps: moving seesaw plank, ledge slopes and the pool bank.
        if(ry_on && y>=ry_s && y<ry_s+{5'b0,ry_h}) begin
            rgb=(x[5]^y[4]) ? 24'h8f7a4d : 24'h9c8355;
            if(y<ry_s+2) rgb=24'hf8d482;
            else if(y==ry_s+2) rgb=24'hcaa463;
            else if(y>=ry_s+{5'b0,ry_h}-10'd1) rgb=24'h3d2f1d;
            else if(x[3:0]==0) rgb=24'h6f5939;
        end
        // Seesaw pivot: amber ball on an A-frame under the plank.
        if(aframe) rgb=y<legy+2 ? 24'hb8a06c : y<legy+4 ? 24'h8b7a51 : 24'h5f5033;
        if(ball) begin
            rgb=y<402 ? 24'hffe45c : 24'hdfae18;
            if(bdx<3 && bdy>3 && y<402) rgb=24'hfff7b0;
            if(bdy>7 || bdx>7) rgb=24'ha9770f;
        end
        if(lava_mid) begin
            rgb=y<MID+2 ? 24'hffdf47 : y<MID+5 ? 24'hff5623 : 24'hbc251b;
            if(wave[2:0]==0 && y==MID) rgb=24'hfff1a0;
        end
        if(lava_pit) begin
            rgb=y<FLOOR+2 ? 24'hffdf47 : y<FLOOR+6 ? 24'hff5623 : 24'hbc251b;
            if(wave[2:0]==0 && y==FLOOR) rgb=24'hfff1a0;
        end
        if(water_pool) begin
            rgb=y<FLOW_Y+2 ? 24'h9cffff : y<FLOW_Y+8 ? 24'h12c8ff : 24'h1464b1;
            if(wave==3 && y==FLOW_Y-2) rgb=24'h9cffff;
        end
        // Railing on the exposed left lip of the basin slab (x 446..452).
        if(y>=10'd336 && y<FLOW_B) begin
            if(x>=10'd446 && x<10'd452 && y<10'd340)
                rgb=y<10'd337 ? 24'he8d29b : y<10'd339 ? 24'hb0955f : 24'h59472c;
            else if(x==10'd446 || x==10'd447 || x==10'd450 || x==10'd451)
                rgb=(x==10'd447 || x==10'd451) ? 24'h5a4830 : 24'ha98f5c;
        end
        // The two exits draw their coloured leaf only while closed. When
        // both actors reach them the doorway is left completely empty.
        if(in_door && state!=WIN) begin
            rgb=24'h55452d;
            if(q<2 || q>=DOOR_W-2 || dy_door<2) rgb=24'h171b11;
            else if(q<4 || q>=DOOR_W-4 || dy_door<4) rgb=24'hd6b36c;
            else if(q<6 || q>=DOOR_W-6 || dy_door<6) rgb=accent;
            if(dy_door>=22 && dy_door<=44 && dist_x<=((dy_door-22)>>1) && (dy_door<38 || dist_x<5))
                rgb=accent;
            if(wet && dy_door>=26 && dy_door<31 && dist_x<=2) rgb=accent;
            if(!wet && dy_door>=30 && dy_door<40 && (dist_x==3 || dist_x==4)) rgb=accent;
            if(dy_door>=54 && dy_door<=55 && dist_x<=6) rgb=accent;
        end
        // Gates: the coloured leaf shows when closed; open leaves a doorway.
        if(gate_green_closed && x>=GRN_L && x<GRN_R && y>=GRN_T-2 && y<GRN_B) begin
            rgb=24'hdcdcd2;
            if(x<GRN_L+1 || x>=GRN_R-1 || y<GRN_T) rgb=24'h8b8b80;
            if(x>=GRN_L+2 && x<GRN_R-2 && y>=GRN_T+4 && y<GRN_B-6) rgb=24'h57c834;
        end
        // Floor plates: the yellow one lowers only under three units of weight.
        if(x>=PADY_L && x<PADY_R && y>=215 && y<MID) begin
            rgb=24'hc96f1c;
            if(x>=PADY_L+2 && x<PADY_R-2 && y>=216 && y<MID-1) rgb=24'hff9424;
            if(x>=PADY_L+4 && x<PADY_R-4 && y>=(yellow_pad ? 220 : 215) && y<(yellow_pad ? 223 : 219))
                rgb=24'hffe04a;
        end
        if(x>=PADG_L && x<PADG_R && y>=83 && y<L2Y) begin
            rgb=24'hc96f1c;
            if(x>=PADG_L+2 && x<PADG_R-2 && y>=84 && y<L2Y-1) rgb=24'hff9424;
            if(x>=PADG_L+4 && x<PADG_R-4 && y>=(green_pad ? 88 : 83) && y<(green_pad ? 91 : 87))
                rgb=24'h57c834;
        end
        // Purple water elevator and its guide rails.
        if(x>=ELEV_X && x<ELEV_X+ELEV_W && y>=elev_y && y<elev_y+ELEV_H) begin
            rgb=y<elev_y+2 ? 24'hfff1c6 : y<elev_y+6 ? 24'hcf55f5 : 24'h5b2a6b;
            if(y>=elev_y+2 && y<elev_y+6 && x[2:0]==0) rgb=24'h9c3dc4;
        end
        if((x==ELEV_X-1 || x==ELEV_X+ELEV_W) && y>=ELEV_TOP && y<=ELEV_LOW+ELEV_H && y[2:0]<4)
            rgb=24'h596080;
        // Floor lever: amber base and a purple ball handle.
        if(x>=LEVER+1 && x<LEVER+LEVER_W-1 && y>=450 && y<FLOOR) begin
            rgb=24'hffd23c;
            if(x==LEVER+1 || x==LEVER+LEVER_W-2 || y==450) rgb=24'h7a4a12;
            if(x>=LEVER+7 && x<LEVER+23 && y>=452 && y<455) rgb=elev_up ? 24'hcf55f5 : 24'h8c2fa8;
        end
        if(y>=441 && y<=450 && (x==LEVER+17+(450-y) || x==LEVER+18+(450-y))) rgb=24'hffd23c;
        if(y>=436 && y<=444 && x>=LEVER+19 && x<=LEVER+27 &&
           x>=LEVER+21 && x<=LEVER+25 && y>=438 && y<=442) rgb=24'hcf55f5;
        // Stone crate: 24 x 48, same block language as the temple.
        if(bu<BOX_W && bv<BOX_H) begin
            rgb=(bu<2 || bv<2 || bu>=BOX_W-2 || bv>=BOX_H-2) ? 24'h24242d :
                (bu<4 || bv<4) ? 24'he5dec9 : (bu>=BOX_W-4 || bv>=BOX_H-4) ? 24'h686775 :
                (bv<BOX_H/2) ? 24'hbcbcc0 : 24'h9a9ba3;
            if(bv>=BOX_H/2-2 && bv<BOX_H/2+2) rgb=24'h6f7080;
            if((bu<6 || bu>=BOX_W-6) && (bv<6 || bv>=BOX_H-6)) rgb=24'hffcb40;
            if((bu==11 || bu==12) && bv>=8 && bv<BOX_H-8) rgb=24'h7c7d8c;
        end
        for(i=0;i<8;i=i+1) begin
            gx=x<gem_x(i) ? gem_x(i)-x : x-gem_x(i);
            gy=y<gem_y(i) ? gem_y(i)-y : y-gem_y(i);
            gem=i<4 ? 24'hff462a : 24'h39dcff;
            if(!gems[i] && gx<10 && gy<10 && gx+gy<=10) begin
                rgb=24'h131615;
                if(gx+gy<=8) rgb=y<gem_y(i) ? gem : i<4 ? 24'hbd2524 : 24'h128bbd;
                if(gx+gy<5 && x<=gem_x(i)) rgb=gem;
                if(gx<3 && gy==3 && y<gem_y(i)) rgb=24'hfffbd6;
                if(anim[4] && gy==0 && gx<=2) rgb=24'hffffff;
            end
            if(x>=26+i*14 && x<35+i*14 && y>=4 && y<=11)
                rgb=gems[i] ? 24'hfff3bc : i<4 ? 24'hff5434 : 24'h51d6ff;
        end
        if(x>=272 && x<368 && y<30) rgb=y>=27 ? 24'hc39952 : 24'h151c12;
        if(y>=4 && y<24 && tx<12 && bits[14-(y-4)/4*3-tx[3:2]]) rgb=24'hffe77e;
        if(x>=318 && x<=321 && ((y>=8 && y<12)||(y>=16 && y<20))) rgb=24'hffe77e;
        if(y>=3 && y<=12 && ((x>=594 && x<598)||(x>=602 && x<606))) rgb=24'hffda60;
        if(!hints && state!=PLAY && state!=DEAD && x>=270 && x<370 && y>=150 && y<184)
            rgb=(y==150 || y==183) ? 24'hdea856 : 24'h171d13;
        if((hints || state!=PLAY) && fx<80 && fx[3:0]<10 && fy<14 &&
            ch[34-fy[3:1]*5-fx[3:1]]) rgb=hints ? (hint_top ? 24'h81cfe2 : 24'hff9d64) : 24'hffdf88;
        if(rx<16 && ry<16 && red!=0) rgb=red;
        if(wx<16 && wy<16 && blue!=0) rgb=blue;
        if(state==DEAD && (x<3 || x>=637 || y<3 || y>=477)) rgb=24'hff4f25;
        if(x>=640 || y>=480) rgb=0;
    end
endmodule
