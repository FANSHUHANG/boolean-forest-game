// Pixel art for the temple. Raster and movement share the same solids.
module temple_view(input clk,input [9:0] x,y,ax,input [8:0] ay,input [9:0] bx,input [8:0] by,
    input [1:0] face,ma,mb,input [5:0] anim,input [9:0] box_x,
    input [8:0] box_y,gold_y,violet_y,input pad1,pad2,lever_up,red_ok,blue_ok,
    input [6:0] gems,input [7:0] seconds,input [2:0] state,output reg [23:0] rgb);
    `include "level2_map.vh"
    wire [9:0] rx=x-ax,ry=y-ay,wx=x-bx,wy=y-by;
    wire [23:0] red,blue;
    temple_sprite r(rx[3:0],ry[3:0],1'b0,face[0],ma,anim[3],red);
    temple_sprite b(wx[3:0],wy[3:0],1'b1,face[1],mb,anim[3],blue);
    wire [4:0] brick=x[4:0]^{y[4],4'b0};
    wire [3:0] row=y[3:0];
    wire [9:0] u=x-box_x,v=y-box_y;
    wire wet=x>=560;
    wire [9:0] door_x=wet ? BLUE_DOOR : RED_DOOR;
    wire [9:0] q=x-door_x;
    wire [9:0] dist_x=q<20 ? 20-q : q-20;
    wire lit=wet ? blue_ok : red_ok;
    wire [23:0] accent=wet ? 24'h69e8ff : 24'hff6638;
    wire left=x<100;
    wire [8:0] plat=left ? gold_y : violet_y;
    wire [9:0] offset_x=left ? x-YL : x-PL;
    wire [9:0] cap_c=offset_x<=7 ? offset_x : offset_x-72;
    wire pad1_pixel=x>=PAD1+PAD_INSET && x<PAD1+PAD_INSET+PADW && y>=MID-7 && y<MID;
    wire pad2_pixel=x>=PAD2+PAD_INSET && x<PAD2+PAD_INSET+PADW && y>=PAD2_Y-7 && y<PAD2_Y;
    wire pressed=pad2_pixel ? pad2 : pad1;
    wire [9:0] pad_lx=pad2_pixel ? x-PAD2-PAD_INSET : x-PAD1-PAD_INSET;
    wire [9:0] pad_ly=y-(pad2_pixel ? PAD2_Y-7 : MID-7);
    wire [9:0] lever_x=lever_up ? x-156 : 179-x;
    wire [1:0] pool=liquid(x,y<420 ? LOW : FLOOR,1);
    wire [9:0] pool_y=y<420 ? LOW : FLOOR;
    wire [9:0] pool_ly=y+10'd9-pool_y;
    wire [4:0] block_u=x[4:0]^{y[3],4'b0};
    wire [7:0] minute=seconds>=8'd180 ? 8'd3 : seconds>=8'd120 ? 8'd2 :
                      seconds>=8'd60 ? 8'd1 : 8'd0;
    wire [7:0] sec=seconds-minute*8'd60;
    wire [3:0] tens=sec>=50 ? 5 : sec>=40 ? 4 : sec>=30 ? 3 :
                    sec>=20 ? 2 : sec>=10 ? 1 : 0;
    wire [7:0] ones=sec-tens*8'd10;
    wire [3:0] digit=x<302 ? 4'd0 : x<320 ? minute[3:0] : x<341 ? tens : ones[3:0];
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
        "W":font=35'b10001_10001_10001_10101_10101_10101_01010;
        "E":font=35'b11111_10000_10000_11110_10000_10000_11111;
        "I":font=35'b11111_00100_00100_00100_00100_00100_11111;
        "L":font=35'b10000_10000_10000_10000_10000_10000_11111;
        "N":font=35'b10001_11001_11001_10101_10011_10011_10001;
        "O":font=35'b01110_10001_10001_10001_10001_10001_01110;
        "P":font=35'b11110_10001_10001_11110_10000_10000_10000;
        "R":font=35'b11110_10001_10001_11110_10100_10010_10001;
        "S":font=35'b01111_10000_10000_01110_00001_00001_11110;
        "T":font=35'b11111_00100_00100_00100_00100_00100_00100;
        "U":font=35'b10001_10001_10001_10001_10001_10001_01110;
        "Y":font=35'b10001_10001_01010_00100_00100_00100_00100;
        "<":font=35'b00000_00100_01000_11111_01000_00100_00000;
        ">":font=35'b00000_00100_00010_11111_00010_00100_00000;
        "^":font=35'b00000_00100_01110_10101_00100_00100_00000;
        default:font=0;
        endcase
    endfunction
    function [23:0] fire_pool_pixel;
        input [9:0] lx,ly;
        input [1:0] ph;
        reg [4:0] top;
        reg [9:0] ax,ey;
        begin
            fire_pool_pixel=24'h000000;
            case(lx)
                0,1,2:top=5'd9;
                3,4,5:top=5'd8;
                6,7:top=5'd7;
                8,9:top=5'd8;
                10,11:top=5'd9;
                12,13,14,15,16,17,18,19,20:top=5'd8;
                21,22,23:top=5'd9;
                24,25,26:top=5'd8;
                27,28:top=5'd7;
                29,30:top=5'd8;
                31,32:top=5'd9;
                33,34,35:top=5'd8;
                36,37:top=5'd7;
                38:top=5'd8;
                39:top=5'd9;
                default:top=5'd9;
            endcase
            if(lx<10'd40 && ly<10'd18 && ly>=top) begin
                if(ly==top) fire_pool_pixel=24'hffdf47;
                else if(ly==top+1'b1) fire_pool_pixel=24'hff8a2b;
                else if(ly<=10'd12) fire_pool_pixel=24'hff5623;
                else if(ly==10'd13) fire_pool_pixel=24'hdd341b;
                else if(ly<=10'd15) fire_pool_pixel=24'hbc251b;
                else if(ly==10'd16) fire_pool_pixel=24'h8f1711;
                else fire_pool_pixel=24'h5b120c;
            end
            if(lx<10'd40 && ly<10'd18) begin
                if(ly==top && (lx==6 || lx==7 || lx==27 || lx==28 ||
                   lx==36 || lx==37 || lx==17 || lx==18 || lx==24 || lx==25))
                    fire_pool_pixel=24'hfff3b0;
                case(ph)
                    2'd1:ax=lx-10'd1;
                    2'd3:ax=lx+10'd1;
                    default:ax=lx;
                endcase
                if(ly==10'd11 && ((ax>=10'd7 && ax<=10'd11) ||
                   (ax>=10'd28 && ax<=10'd32))) fire_pool_pixel=24'hff9f3f;
                if(ly==10'd12 && ((ax>=10'd15 && ax<=10'd19) ||
                   (ax>=10'd35 && ax<=10'd38))) fire_pool_pixel=24'he23b1c;
                if(ly==10'd14 && ax>=10'd11 && ax<=10'd16) fire_pool_pixel=24'hdd341b;
                ey=(ph==2'd2) ? (ly+10'd1) : ly;
                if(lx==8 && ey==5) fire_pool_pixel=24'hfff3b0;
                if(lx==9 && ey==6) fire_pool_pixel=24'hff8a2b;
                if(lx==32 && ey==4) fire_pool_pixel=24'hfff3b0;
                if(lx==34 && ey==7) fire_pool_pixel=24'hff8a2b;
                if(lx==3 && ey==6) fire_pool_pixel=24'hff8a2b;
                if(lx==23 && ey==5) fire_pool_pixel=24'hffdf47;
            end
        end
    endfunction
    function [23:0] water_pool_pixel;
        input [9:0] lx,ly;
        input [1:0] ph;
        reg [4:0] top;
        reg [9:0] ax,ey;
        begin
            water_pool_pixel=24'h000000;
            case(lx)
                0,1:top=5'd9;
                2,3,4,5:top=5'd8;
                6,7:top=5'd7;
                8,9:top=5'd8;
                10,11:top=5'd9;
                12,13,14,15:top=5'd8;
                16,17:top=5'd7;
                18,19:top=5'd8;
                20,21:top=5'd9;
                22,23,24,25:top=5'd8;
                26,27:top=5'd7;
                28,29:top=5'd8;
                30,31:top=5'd9;
                32,33,34,35:top=5'd8;
                36,37:top=5'd7;
                38:top=5'd8;
                39:top=5'd9;
                default:top=5'd9;
            endcase
            if(lx<10'd40 && ly<10'd18 && ly>=top) begin
                if(ly==top) water_pool_pixel=24'h9cffff;
                else if(ly==top+1'b1) water_pool_pixel=24'h5ee8ff;
                else if(ly<=10'd12) water_pool_pixel=24'h12c8ff;
                else if(ly==10'd13) water_pool_pixel=24'h0fb4ef;
                else if(ly<=10'd15) water_pool_pixel=24'h1464b1;
                else if(ly==10'd16) water_pool_pixel=24'h0f4e8f;
                else water_pool_pixel=24'h0a3562;
            end
            if(lx<10'd40 && ly<10'd18) begin
                if(ly==top && (lx==6 || lx==7 || lx==16 || lx==17 ||
                   lx==26 || lx==27 || lx==36 || lx==37)) water_pool_pixel=24'heaffff;
                if(ly==8 && (lx==5 || lx==8 || lx==25 || lx==28)) water_pool_pixel=24'heaffff;
                case(ph)
                    2'd1:ax=lx-10'd1;
                    2'd3:ax=lx+10'd1;
                    default:ax=lx;
                endcase
                if(ly==10'd11 && ((ax>=10'd7 && ax<=10'd11) ||
                   (ax>=10'd27 && ax<=10'd31))) water_pool_pixel=24'h7aecff;
                if(ly==10'd12 && ((ax>=10'd15 && ax<=10'd18) ||
                   (ax>=10'd33 && ax<=10'd36))) water_pool_pixel=24'h2ed6ff;
                if(ly==10'd14 && ax>=10'd20 && ax<=10'd24) water_pool_pixel=24'h1e78c8;
                ey=(ph==2'd2) ? (ly+10'd1) : ly;
                if(lx==9 && (ey==4 || ey==5 || ey==6)) water_pool_pixel=24'h9cffff;
                if(lx==13 && (ey==4 || ey==5 || ey==6)) water_pool_pixel=24'h9cffff;
                if((lx==10 || lx==11 || lx==12) && (ey==3 || ey==7)) water_pool_pixel=24'h9cffff;
                if(lx==10 && ey==4) water_pool_pixel=24'heaffff;
                if(lx==29 && (ey==3 || ey==4 || ey==5)) water_pool_pixel=24'h9cffff;
                if(lx==33 && (ey==3 || ey==4 || ey==5)) water_pool_pixel=24'h9cffff;
                if((lx==30 || lx==31 || lx==32) && (ey==2 || ey==6)) water_pool_pixel=24'h9cffff;
                if(lx==30 && ey==3) water_pool_pixel=24'heaffff;
                if(lx==19 && (ey==4 || ey==6)) water_pool_pixel=24'h9cffff;
                if((lx==18 || lx==20) && ey==5) water_pool_pixel=24'h9cffff;
                if(lx==19 && ey==5) water_pool_pixel=24'heaffff;
                if(lx==37 && (ey==5 || ey==7)) water_pool_pixel=24'h9cffff;
                if((lx==36 || lx==38) && ey==6) water_pool_pixel=24'h9cffff;
                if(lx==37 && ey==6) water_pool_pixel=24'heaffff;
                if(lx==15 && ey==3) water_pool_pixel=24'h9cffff;
                if(lx==24 && ey==6) water_pool_pixel=24'h9cffff;
            end
        end
    endfunction
    function [23:0] venom_pool_pixel;
        input [9:0] lx,ly;
        input [1:0] ph;
        reg [4:0] top;
        reg [9:0] ax,ey;
        begin
            venom_pool_pixel=24'h000000;
            case(lx)
                0,1,2,3:top=5'd9;
                4,5,6:top=5'd8;
                7,8,9,10,11,12:top=5'd7;
                13,14,15,16:top=5'd8;
                17,18,19,20:top=5'd9;
                21,22,23,24:top=5'd8;
                25,26,27,28:top=5'd7;
                29,30,31:top=5'd8;
                32,33,34,35,36,37:top=5'd7;
                38,39,40,41:top=5'd8;
                42,43,44,45:top=5'd9;
                46,47,48,49:top=5'd8;
                50,51,52,53:top=5'd7;
                54,55,56:top=5'd8;
                57,58,59:top=5'd9;
                default:top=5'd9;
            endcase
            if(lx<10'd60 && ly<10'd18 && ly>=top) begin
                if(ly==top) venom_pool_pixel=24'hbeff52;
                else if(ly==top+1'b1) venom_pool_pixel=24'h8df247;
                else if(ly<=10'd12) venom_pool_pixel=24'h60eb2e;
                else if(ly==10'd13) venom_pool_pixel=24'h47d938;
                else if(ly<=10'd15) venom_pool_pixel=24'h209538;
                else if(ly==10'd16) venom_pool_pixel=24'h16682b;
                else venom_pool_pixel=24'h0d3b1b;
            end
            if(lx<10'd60 && ly<10'd18) begin
                if(ly==10'd7 && lx>=10'd8 && lx<=10'd11) venom_pool_pixel=24'he6ff91;
                if(ly==10'd8 && lx>=10'd31 && lx<=10'd34) venom_pool_pixel=24'he6ff91;
                if(ly==10'd7 && lx>=10'd51 && lx<=10'd53) venom_pool_pixel=24'he6ff91;
                case(ph)
                    2'd1:ax=lx-10'd1;
                    2'd3:ax=lx+10'd1;
                    default:ax=lx;
                endcase
                if(ly==10'd11 && ((ax>=10'd6 && ax<=10'd12) ||
                   (ax>=10'd29 && ax<=10'd36) || (ax>=10'd49 && ax<=10'd55)))
                    venom_pool_pixel=24'h9df54d;
                if(ly==10'd12 && ((ax>=10'd18 && ax<=10'd22) ||
                   (ax>=10'd42 && ax<=10'd46))) venom_pool_pixel=24'h3bd23b;
                if(ly==10'd15 && ax>=10'd23 && ax<=10'd29) venom_pool_pixel=24'h1a7a2f;
                if(ly==10'd14 && ((ax>=10'd4 && ax<=10'd8) ||
                   (ax>=10'd37 && ax<=10'd41) || (ax>=10'd56 && ax<=10'd58)))
                    venom_pool_pixel=24'h2ab943;
                ey=(ph==2'd2) ? (ly+10'd1) : ly;
                // 7x7 空心毒泡（中心 18,5）
                if((ey==2 || ey==8) && lx>=16 && lx<=20) venom_pool_pixel=24'hbeff52;
                if((lx==15 || lx==21) && ey>=3 && ey<=7) venom_pool_pixel=24'hbeff52;
                if((lx==16 || lx==17) && ey==3) venom_pool_pixel=24'he6ff91;
                if(lx==16 && ey==4) venom_pool_pixel=24'he6ff91;
                if(lx==20 && ey==7) venom_pool_pixel=24'h60eb2e;
                // 5x5 空心毒泡（中心 43,5）
                if(lx==42 && ey==3) venom_pool_pixel=24'hbeff52;
                if(lx==43 && ey==3) venom_pool_pixel=24'hbeff52;
                if(lx==44 && ey==3) venom_pool_pixel=24'hbeff52;
                if((lx==41 || lx==45) && ey>=4 && ey<=6) venom_pool_pixel=24'hbeff52;
                if((lx==42 || lx==43 || lx==44) && ey==7) venom_pool_pixel=24'hbeff52;
                if(lx==42 && ey==4) venom_pool_pixel=24'he6ff91;
                // 3x3 空心毒泡（中心 54,6 和 3,7）
                if(lx==54 && ey==5) venom_pool_pixel=24'hbeff52;
                if((lx==53 || lx==55) && ey==6) venom_pool_pixel=24'hbeff52;
                if(lx==54 && ey==7) venom_pool_pixel=24'hbeff52;
                if(lx==54 && ey==6) venom_pool_pixel=24'he6ff91;
                if(lx==3 && ey==6) venom_pool_pixel=24'hbeff52;
                if((lx==2 || lx==4) && ey==7) venom_pool_pixel=24'hbeff52;
                if(lx==3 && ey==8) venom_pool_pixel=24'hbeff52;
                if(lx==3 && ey==7) venom_pool_pixel=24'he6ff91;
                if((lx==26 || lx==37) && ey==3) venom_pool_pixel=24'he6ff91;
                if(lx==10 && ey==4) venom_pool_pixel=24'he6ff91;
            end
        end
    endfunction
    `include "level2_bg_v5.vh"
    // Background decoration in Block RAM: 80x60 tilemap -> 714-tile 8x8 atlas.
    // The map is read four scan pixels ahead and the atlas two pixels ahead,
    // with address/output registers, so the synchronous BRAM outputs line up
    // with pixel_x/pixel_y and all RAMB address pins are driven by
    // reset-free registers (no REQP async-control DRC warnings).
    // The atlas is split in two banks so each fits a 7-series BRAM depth.
    reg [9:0] bg_tid_q;
    reg [5:0] bg_tile0_q,bg_tile1_q;
    // Keep these address pipeline registers out of the RAMB output-register
    // packing so the RAMB address pins are driven by reset-free FFs.
    (* DONT_TOUCH = "TRUE" *) reg [12:0] bg_map_addr_q;
    (* DONT_TOUCH = "TRUE" *) reg [14:0] bg_atlas_addr_q;
    reg bg_atlas_bank_q,bg_bank_q;
    reg [9:0] bg_map_mem [0:4800];
    reg [5:0] bg_tile0_mem [0:32767];
    reg [5:0] bg_tile1_mem [0:16383];
    wire [9:0] bg_p1x = (x==10'd799) ? 10'd0 : x+10'd1;
    wire [9:0] bg_p1y = (x==10'd799) ? ((y==10'd524) ? 10'd0 : y+10'd1) : y;
    wire [9:0] bg_p2x = (bg_p1x==10'd799) ? 10'd0 : bg_p1x+10'd1;
    wire [9:0] bg_p2y = (bg_p1x==10'd799) ? ((bg_p1y==10'd524) ? 10'd0 : bg_p1y+10'd1) : bg_p1y;
    wire [9:0] bg_p3x = (bg_p2x==10'd799) ? 10'd0 : bg_p2x+10'd1;
    wire [9:0] bg_p3y = (bg_p2x==10'd799) ? ((bg_p2y==10'd524) ? 10'd0 : bg_p2y+10'd1) : bg_p2y;
    wire [9:0] bg_p4x = (bg_p3x==10'd799) ? 10'd0 : bg_p3x+10'd1;
    wire [9:0] bg_p4y = (bg_p3x==10'd799) ? ((bg_p3y==10'd524) ? 10'd0 : bg_p3y+10'd1) : bg_p3y;
    wire bg_map_active = (bg_p4x<10'd640) && (bg_p4y<10'd480);
    wire [12:0] bg_map_idx = bg_map_active ? (bg_p4y[8:3]*7'd80 + bg_p4x[9:3] + 13'd1) : 13'd0;
    wire [14:0] bg_atlas_addr = {bg_tid_q[8:0],bg_p2y[2:0],bg_p2x[2:0]};
    initial begin
        $readmemh("level2_bg_map.hex", bg_map_mem);
        $readmemh("level2_bg_tiles0.hex", bg_tile0_mem);
        $readmemh("level2_bg_tiles1.hex", bg_tile1_mem);
    end
    always @(posedge clk) begin
        bg_map_addr_q   <= bg_map_idx;
        bg_atlas_addr_q <= bg_atlas_addr;
        bg_atlas_bank_q <= bg_tid_q[9];
        bg_tid_q        <= bg_map_mem[bg_map_addr_q];
        bg_tile0_q      <= bg_tile0_mem[bg_atlas_addr_q];
        bg_tile1_q      <= bg_tile1_mem[bg_atlas_addr_q];
        bg_bank_q       <= bg_atlas_bank_q;
    end
    wire [5:0] bg_tile_q = bg_bank_q ? bg_tile1_q : bg_tile0_q;
    function [23:0] lever_sprite;
        input [4:0] yy,xx;
        begin
            lever_sprite=24'h000000;
            case(yy)
                5'd0: if(xx>=1 && xx<=8) lever_sprite=24'h160e09;
                5'd1: begin
                    if(xx>=1 && xx<=8) lever_sprite=24'h160e09;
                    if(xx>=2 && xx<=6) lever_sprite=24'hffdc3c;
                end
                5'd2,5'd3,5'd4: begin
                    if(xx==8) lever_sprite=24'h160e09;
                    if(xx==1 || xx==7) lever_sprite=24'hc98a20;
                    if(xx==2) lever_sprite=24'hffdc3c;
                    if(xx>=3 && xx<=6) lever_sprite=24'hfff7d6;
                end
                5'd5: begin
                    if(xx==8) lever_sprite=24'h160e09;
                    if(xx==1 || (xx>=5 && xx<=7)) lever_sprite=24'hc98a20;
                    if(xx>=2 && xx<=3) lever_sprite=24'hffdc3c;
                    if(xx==4) lever_sprite=24'hfff7d6;
                end
                5'd6: begin
                    if(xx==8) lever_sprite=24'h160e09;
                    if(xx==1 || (xx>=5 && xx<=7)) lever_sprite=24'hc98a20;
                    if(xx>=2 && xx<=4) lever_sprite=24'hffdc3c;
                end
                5'd7: begin
                    if((xx>=1 && xx<=2) || (xx>=7 && xx<=8)) lever_sprite=24'h160e09;
                    if(xx>=3 && xx<=6) lever_sprite=24'hc98a20;
                end
                5'd8: begin
                    if(xx==7) lever_sprite=24'h160e09;
                    if(xx>=5 && xx<=6) lever_sprite=24'he7b447;
                end
                5'd9: begin
                    if(xx==5 || xx==8) lever_sprite=24'h160e09;
                    if(xx>=6 && xx<=7) lever_sprite=24'he7b447;
                end
                5'd10,5'd11: begin
                    if(xx==6 || xx==9) lever_sprite=24'h160e09;
                    if(xx>=7 && xx<=8) lever_sprite=24'he7b447;
                end
                5'd12: if(xx>=7 && xx<=9) lever_sprite=24'he7b447;
                5'd13,5'd14: begin
                    if(xx==7 || xx==10) lever_sprite=24'h160e09;
                    if(xx>=8 && xx<=9) lever_sprite=24'he7b447;
                end
                5'd15,5'd16: begin
                    if(xx==8 || xx==11) lever_sprite=24'h160e09;
                    if(xx>=9 && xx<=10) lever_sprite=24'he7b447;
                end
                5'd17: begin
                    if(xx==9 || xx==12) lever_sprite=24'h160e09;
                    if(xx>=10 && xx<=11) lever_sprite=24'he7b447;
                end
                5'd18: begin
                    if(xx>=7 && xx<=16) lever_sprite=24'h160e09;
                    if(xx>=10 && xx<=12) lever_sprite=24'he7b447;
                end
                5'd19: begin
                    if(xx>=7 && xx<=16) lever_sprite=24'h160e09;
                    if((xx>=8 && xx<=9) || (xx>=13 && xx<=15)) lever_sprite=24'hffe6a0;
                    if(xx>=10 && xx<=12) lever_sprite=24'he7b447;
                end
                5'd20,5'd21: begin
                    if(xx>=7 && xx<=16) lever_sprite=24'h160e09;
                    if((xx>=8 && xx<=9) || (xx>=14 && xx<=15)) lever_sprite=24'h9a7835;
                    if(xx>=10 && xx<=13) lever_sprite=24'hffdc68;
                end
                5'd22: begin
                    lever_sprite=24'h160e09;
                    if(xx>=8 && xx<=15) lever_sprite=24'h9a7835;
                end
                5'd23,5'd24,5'd25: begin
                    lever_sprite=24'h160e09;
                    if(xx>=3 && xx<=20) lever_sprite=24'h8f8a75;
                    if(xx>=1 && xx<=2) lever_sprite=24'hc3bda5;
                    if(xx>=21 && xx<=22) lever_sprite=24'h575448;
                end
                default: lever_sprite=24'h160e09;
            endcase
        end
    endfunction
    wire hints=y>400;
    wire [39:0] msg=hints ? (y<432 ? "< ^ >" : "A W D") :
        state==DEAD ? "     " : state==HOLD ? "PAUSE" : state==WIN ? " WIN " : state==LOST ? "LOST " : "READY";
    wire [9:0] fx=hints ? x-76 : x-282;
    wire [9:0] fy=hints ? (y<432 ? y-409 : y-445) : y-216;
    wire [34:0] ch=font(msg[39-fx[6:4]*8 -: 8]);
    integer i;
    reg [9:0] gx,gy;
    reg [23:0] gem,lever_pixel,pool_pixel;
    always @* begin
        // Jungle temple backdrop: mossy ashlar, corbelled shrines, carved reliefs and vines.
        rgb=temple_bg_pixel(x,y,bg_tile_q);
        if(rock(x,y,1,1)) begin
            rgb=(x[5]^y[4]) ? 24'h897045 : 24'h967c50;
            if(row[2:0]==0 || block_u==0) rgb=24'h58462d;
            else if(row[2:0]==1 || block_u==1) rgb=24'hb69a60;
            else if(block_u==6 && row[2:0]==5) rgb=24'h6f5939;
            if(x<16 || x>=624 || y<16 || y>=464) rgb=brick==0 || row==0 ? 24'h312a1e : 24'h645335;
            if(!rock(x,y-1,1,1)) rgb=24'hf8d482;
            else if(!rock(x,y-3,1,1)) rgb=24'hcaa463;
            else if(!rock(x,y+1,1,1)) rgb=24'h161a10;
            else if(!rock(x,y+3,1,1)) rgb=24'h503b29;
        end
        if(pool==FIRE) begin
            pool_pixel=fire_pool_pixel(x-10'd260,pool_ly,anim[4:3]);
            if(pool_pixel!=24'h000000) rgb=pool_pixel;
        end else if(pool==WATER) begin
            pool_pixel=water_pool_pixel(x-10'd392,pool_ly,anim[4:3]);
            if(pool_pixel!=24'h000000) rgb=pool_pixel;
        end else if(pool==VENOM) begin
            pool_pixel=venom_pool_pixel(x-10'd356,pool_ly,anim[4:3]);
            if(pool_pixel!=24'h000000) rgb=pool_pixel;
        end
        if(q<DOOR_W && y>=40 && y<ROOF) begin
            rgb=lit ? accent : 24'h55452d;
            if(q<3 || q>=37 || y<43) rgb=24'h171b11;
            else if(q<6 || q>=34 || y<46) rgb=24'hd6b36c;
            else if(q<8 || q>=32 || y<48) rgb=accent;
            if(lit && q>=8 && q<32 && y>=48) rgb=24'h202019;
            if(y>=53 && y<=71 && dist_x<=((y-53)>>1) && (y<68 || dist_x<6)) begin
                rgb=accent;
                if(y>62 && dist_x<3) rgb=wet ? 24'hdeffff : 24'hffea68;
            end
            if(!wet && y>=57 && y<69 && (dist_x==5 || dist_x==6 || (dist_x==7 && y<64))) rgb=accent;
            if(wet && y==70 && dist_x>3) rgb=lit ? 24'h202019 : 24'h55452d;
            if(y>=80 && y<=81 && dist_x<=6) rgb=accent;
        end
        if(offset_x<80 && y>=plat && y<plat+LH) begin
            if(left) begin
                rgb=24'h3a2818;
                if(y==plat && offset_x>=2 && offset_x<=77) rgb=24'hfff7d6;
                if(y==plat+1 && offset_x>=1 && offset_x<=78) rgb=24'hffdc68;
                if((y==plat+2 || y==plat+3) && offset_x>=1 && offset_x<=78) rgb=24'he7b447;
                if(y==plat+4 && offset_x>=1 && offset_x<=78) rgb=24'hc88a2a;
                if(y==plat+5 && offset_x>=1 && offset_x<=78) rgb=24'h9a6628;
                if(y==plat+6 && offset_x>=2 && offset_x<=77) rgb=24'hffb233;
                if(offset_x<=7 || offset_x>=72) begin
                    rgb=24'h3a2818;
                    if(y==plat+1 && cap_c>=1 && cap_c<=6) rgb=24'hffe6a0;
                    if(y==plat+2 || y==plat+3) begin
                        if(cap_c>=1 && cap_c<=2) rgb=24'hd19a3d;
                        else if(cap_c>=3 && cap_c<=6) rgb=24'h9a7835;
                    end
                    if((y==plat+4 || y==plat+5) && cap_c>=1 && cap_c<=6) rgb=24'h9a7835;
                    if(y==plat+6 && cap_c>=3 && cap_c<=6) rgb=24'h5a3d24;
                    if((y==plat+3 || y==plat+4) && cap_c>=4 && cap_c<=5) rgb=24'hfff1c6;
                end
                if(offset_x>=13 && offset_x<=66 && y>=plat+1 && y<=plat+5) begin
                    rgb=24'hc88a2a;
                    if(y==plat+1) rgb=24'hffe6a0;
                    if(y==plat+5) rgb=24'h8c5a1f;
                end
                if((y==plat+3 || y==plat+4) &&
                   ((offset_x>=17 && offset_x<=18) || (offset_x>=29 && offset_x<=30) ||
                    (offset_x>=41 && offset_x<=42) || (offset_x>=53 && offset_x<=54) ||
                    (offset_x>=63 && offset_x<=64))) begin
                    rgb=24'h3a2818;
                    if(y==plat+3 && (offset_x==17 || offset_x==29 || offset_x==41 ||
                                     offset_x==53 || offset_x==63)) rgb=24'hfff1c6;
                end
            end else begin
                rgb=24'h191322;
                if(y==plat && offset_x>=2 && offset_x<=77) rgb=24'hf8e5ff;
                if(y==plat+1 && offset_x>=1 && offset_x<=78) rgb=24'he0b8ff;
                if((y==plat+2 || y==plat+3) && offset_x>=1 && offset_x<=78) rgb=24'h7b5da4;
                if(y==plat+4 && offset_x>=1 && offset_x<=78) rgb=24'h574178;
                if(y==plat+5 && offset_x>=1 && offset_x<=78) rgb=24'h37294f;
                if(y==plat+6 && offset_x>=2 && offset_x<=77) rgb=24'hc46be8;
                if(offset_x<=7 || offset_x>=72) begin
                    rgb=24'h191322;
                    if(y==plat+1 && cap_c>=1 && cap_c<=6) rgb=24'hf4d9ff;
                    if(y==plat+2 || y==plat+3) begin
                        if(cap_c>=1 && cap_c<=2) rgb=24'hc59be8;
                        else if(cap_c>=3 && cap_c<=6) rgb=24'h7a5a9b;
                    end
                    if((y==plat+4 || y==plat+5) && cap_c>=1 && cap_c<=6) rgb=24'h7a5a9b;
                    if(y==plat+6 && cap_c>=3 && cap_c<=6) rgb=24'h4a3566;
                    if((y==plat+3 || y==plat+4) && cap_c>=4 && cap_c<=5) rgb=24'hf8e5ff;
                end
                if(offset_x>=13 && offset_x<=66 && y>=plat+1 && y<=plat+5) begin
                    rgb=24'h574178;
                    if(y==plat+1) rgb=24'he0b8ff;
                    if(y==plat+5) rgb=24'h38294f;
                end
                if((y==plat+3 || y==plat+4) &&
                   ((offset_x>=17 && offset_x<=18) || (offset_x>=29 && offset_x<=30) ||
                    (offset_x>=41 && offset_x<=42) || (offset_x>=53 && offset_x<=54) ||
                    (offset_x>=63 && offset_x<=64))) begin
                    rgb=24'h191322;
                    if(y==plat+3 && (offset_x==17 || offset_x==29 || offset_x==41 ||
                                     offset_x==53 || offset_x==63)) rgb=24'hf8e5ff;
                end
            end
        end
        if((pad1_pixel || pad2_pixel) && (!pressed || pad_ly>=2)) begin
            rgb=24'h18081f;
            if(!pressed) begin
                if(pad_ly==0 && pad_lx>=2 && pad_lx<=18) rgb=24'hf2c4ff;
                if(pad_ly==1) begin
                    if(pad_lx>=1 && pad_lx<=19) rgb=24'hcc66e2;
                    if(pad_lx>=6 && pad_lx<=14) rgb=24'h7d2792;
                    if((pad_lx>=7 && pad_lx<=8) || (pad_lx>=12 && pad_lx<=13)) rgb=24'hfff0ff;
                end
                if(pad_ly==2) begin
                    if(pad_lx>=1 && pad_lx<=19) rgb=24'ha338ad;
                    if((pad_lx>=3 && pad_lx<=4) || (pad_lx>=16 && pad_lx<=17)) rgb=24'hf0a8ff;
                    if((pad_lx>=8 && pad_lx<=9) || (pad_lx>=11 && pad_lx<=12)) rgb=24'hfff0ff;
                end
                if(pad_ly==3) begin
                    if(pad_lx>=1 && pad_lx<=19) rgb=24'h8e2da4;
                    if((pad_lx>=3 && pad_lx<=4) || (pad_lx>=16 && pad_lx<=17)) rgb=24'hf0a8ff;
                    if(pad_lx>=9 && pad_lx<=11) rgb=24'hfff0ff;
                end
                if(pad_ly==4 && pad_lx>=1 && pad_lx<=19) rgb=24'h6e2584;
                if(pad_ly==5 && pad_lx>=1 && pad_lx<=19) rgb=24'h4a1658;
                if(pad_ly==6 && pad_lx>=2 && pad_lx<=18) rgb=24'h31103a;
            end else begin
                // 踩下状态：上沿下沉 2px，高度从 7px 压到 5px，保留两行箭头。
                if(pad_ly==2 && pad_lx>=2 && pad_lx<=18) rgb=24'hcc66e2;
                if(pad_ly==3) begin
                    if(pad_lx>=1 && pad_lx<=19) rgb=24'ha338ad;
                    if(pad_lx>=6 && pad_lx<=14) rgb=24'h641c75;
                    if((pad_lx>=3 && pad_lx<=4) || (pad_lx>=16 && pad_lx<=17)) rgb=24'hf0a8ff;
                    if((pad_lx>=7 && pad_lx<=9) || (pad_lx>=11 && pad_lx<=13)) rgb=24'hfff0ff;
                end
                if(pad_ly==4) begin
                    if(pad_lx>=1 && pad_lx<=19) rgb=24'h6e2584;
                    if(pad_lx>=6 && pad_lx<=14) rgb=24'h4d1760;
                    if(pad_lx>=9 && pad_lx<=11) rgb=24'hfff0ff;
                end
                if(pad_ly==5 && pad_lx>=1 && pad_lx<=19) rgb=24'h4a1658;
                if(pad_ly==6 && pad_lx>=2 && pad_lx<=18) rgb=24'h31103a;
            end
        end
        if(x>=156 && x<=179 && y>=365 && y<=391) begin
            lever_pixel=lever_sprite(y-10'd365,lever_x[4:0]);
            if(lever_pixel!=24'h000000) rgb=lever_pixel;
        end
        if(u<SIDE && v<SIDE) begin
            rgb=u==0 || v==0 || u==23 || v==23 ? 24'h24242d :
                u<3 || v<3 ? 24'he5dec9 : u>=20 || v>=20 ? 24'h686775 :
                u+v<24 ? 24'hbcbcc0 : 24'h9a9ba3;
            if((u<5 || u>=19) && (v<5 || v>=19)) rgb=24'hffcb40;
        end
        for(i=0;i<7;i=i+1) begin
            gx=x<gem_x(i) ? gem_x(i)-x : x-gem_x(i);
            gy=y<gem_y(i) ? gem_y(i)-y : y-gem_y(i);
            gem=i<3 ? 24'hff462a : 24'h39dcff;
            if(!gems[i] && gx<10 && gy<10 && gx+gy<=10) begin
                rgb=24'h131615;
                if(gx+gy<=8) rgb=y<gem_y(i) ? gem : i<3 ? 24'hbd2524 : 24'h128bbd;
                if(gx+gy<5 && x<=gem_x(i)) rgb=gem;
                if(gx<3 && gy==3 && y<gem_y(i)) rgb=24'hfffbd6;
                if(anim[4] && gy==0 && gx<=2) rgb=24'hffffff;
            end
            if(x>=26+i*14 && x<35+i*14 && y>=4 && y<=11)
                rgb=gems[i] ? 24'hfff3bc : i<3 ? 24'hff5434 : 24'h51d6ff;
        end
        if(x>=272 && x<368 && y<30) rgb=y>=27 ? 24'hc39952 : 24'h151c12;
        if(y>=4 && y<24 && tx<12 && bits[14-(y-4)/4*3-tx[3:2]]) rgb=24'hffe77e;
        if(x>=318 && x<=321 && ((y>=8 && y<12)||(y>=16 && y<20))) rgb=24'hffe77e;
        if(y>=3 && y<=12 && ((x>=594 && x<598)||(x>=602 && x<606))) rgb=24'hffda60;
        if(!hints && state!=PLAY && state!=DEAD && x>=270 && x<370 && y>=206 && y<240)
            rgb=(y==206 || y==239) ? 24'hdea856 : 24'h171d13;
        if((hints || state!=PLAY) && fx<80 && fx[3:0]<10 && fy<14 &&
            ch[34-fy[3:1]*5-fx[3:1]]) rgb=hints ? (y<432 ? 24'h81cfe2 : 24'hff9d64) : 24'hffdf88;
        if(rx<16 && ry<16 && red!=0) rgb=red;
        if(wx<16 && wy<16 && blue!=0) rgb=blue;
        if(state==DEAD && (x<3 || x>=637 || y<3 || y>=477)) rgb=24'hff4f25;
        if(x>=640 || y>=480) rgb=0;
    end
endmodule
module temple_sprite(input [3:0] x,y,input water,face,input [1:0] motion,
                     input step,output reg [23:0] rgb);
    wire [3:0] u=face ? x : 15-x;
    wire [3:0] d=u<8 ? 7-u : u-8;
    wire [23:0] light=water ? 24'h47edff : 24'hff6422;
    wire [23:0] dark=water ? 24'h0f80c3 : 24'hc7271a;
    wire [23:0] rim=24'h110f16;
    wire [3:0] foot=motion==1 && step ? 4 : motion==2 ? 3 : 2;
    always @* begin
        rgb=0;
        if(y>=10 && y<=13 && d<=4) rgb=d>=3 ? rim : dark;
        if(y>=14 && y<=(motion==2 ? 14 : 15) && (d==foot || d+1==foot)) rgb=y==15 ? rim : light;
        if((y>=4 && y<=10 && d<=6) || (y==3 && d<=4) || (y==11 && d<=4)) begin
            rgb=(d==6 || y==11 || y==3) ? rim : (y>=10 || u<4) ? dark : light;
            if(y>=6 && y<=8 && (u==5 || u==6 || u==10 || u==11))
                rgb=water ? 24'he3fcff : 24'hffed69;
            if(y>=7 && y<=8 && (u==6 || u==11)) rgb=rim;
            if(y==5 && (u==4 || u==5)) rgb=24'hfff8e6;
        end
        if(y<5 && (water ? (d<=y && d<=2) :
             (d<=y || (d>=4 && d<=5 && y>=2)))) rgb=light;
        if(water && y==2 && u==7) rgb=24'hffffff;
    end
endmodule
