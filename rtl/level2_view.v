// Pixel art for the temple. Raster and movement share the same solids.
module temple_view(input [9:0] x,y,ax,input [8:0] ay,input [9:0] bx,input [8:0] by,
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
    wire pad1_pixel=x>=PAD1+5 && x<PAD1+26 && y>=MID-7 && y<MID;
    wire pad2_pixel=x>=PAD2+5 && x<PAD2+26 && y>=PAD2_Y-7 && y<PAD2_Y;
    wire pressed=pad2_pixel ? pad2 : pad1;
    wire [9:0] pad_lx=pad2_pixel ? x-PAD2-5 : x-PAD1-5;
    wire [9:0] pad_ly=y-(pad2_pixel ? PAD2_Y-7 : MID-7);
    wire [9:0] lever_x=lever_up ? x-156 : 179-x;
    wire [1:0] pool=liquid(x,y<420 ? LOW : FLOOR,1);
    wire [9:0] pool_y=y<420 ? LOW : FLOOR;
    wire [23:0] surface=pool==FIRE ? 24'hffdf47 : pool==WATER ? 24'h9cffff : 24'hbeff52;
    wire [23:0] fluid=pool==FIRE ? 24'hff5623 : pool==WATER ? 24'h12c8ff : 24'h60eb2e;
    wire [23:0] deep=pool==FIRE ? 24'hbc251b : pool==WATER ? 24'h1464b1 : 24'h209538;
    wire [3:0] wave=x[3:0]+{anim[4:3],2'b00};
    wire [9:0] vine=x[6:0]-(y[6] ? 28 : 88);
    wire [5:0] leaf_h=y[5:0];
    wire [9:0] leaf_x=vine+(leaf_h[3] ? 1 : 0);
    wire [6:0] arch=x[6:0]<64 ? 63-x[6:0] : x[6:0]-64;
    wire [6:0] arch_y=y[6:0];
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
    reg [23:0] gem,lever_pixel;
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
        if((x==29 || x==82 || x==557 || x==610) && y[2:0]<4 &&
           (left ? (y>=MID && y<LOW) : (y>=HIGH && y<MID))) rgb=left ? 24'h9a7835 : 24'h87508e;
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
        if(pool!=DRY && y>=pool_y-9 && y<pool_y+9) begin
            if(y>=pool_y) rgb=y==pool_y ? surface : y<pool_y+5 ? fluid : deep;
            else if(y>=pool_y-3 && wave<6) rgb=fluid;
            else if(wave==3 && y==pool_y-6) rgb=surface;
            else rgb=pool==FIRE ? 24'h5f371a : pool==WATER ? 24'h174449 : 24'h31541f;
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
