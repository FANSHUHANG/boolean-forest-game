// Pixel art for the workshop. Raster and movement share the same solids.
module forest_view(input clk,input [9:0] x,y,ax,input [8:0] ay,input [9:0] bx,input [8:0] by,
    input [1:0] face,ma,mb,input [5:0] anim,input [9:0] box_x,input [8:0] box_y,
    input [8:0] elev_y,input [6:0] tilt_mag,input tilt_neg,
    input gate_green_closed,
    input yellow_pad,green_pad,input elev_up,input red_ok,blue_ok,input [7:0] gems,
    input [6:0] seconds,input [2:0] state,output reg [23:0] rgb);
    `include "level1_map.vh"
    // The alcove tile lives in block RAM: address the next raster pixel so
    // the synchronous read lands on the current pixel with no extra latency.
    wire [9:0] bg_nx=(x==10'd799) ? 10'd0 : x+10'd1;
    wire [9:0] bg_ny=(x==10'd799) ? ((y==10'd524) ? 10'd0 : y+10'd1) : y;
    wire [6:0] bg_ax=bg_nx[6:0]-7'd30;
    wire [6:0] bg_yy=bg_ny[6:0];
    wire bg_in=(bg_ax<=7'd68) && (bg_yy>=7'd28) && (bg_yy<=7'd110);
    wire [6:0] bg_row=bg_yy-7'd28;
    wire [1:0] bg_typ=bg_nx[8:7]+bg_ny[8:7];
    wire [14:0] bg_rowmul={8'b0,bg_row}*15'd69;
    reg [14:0] bg_base;
    always @* begin
        case(bg_typ)
            2'd0: bg_base=15'd0;
            2'd1: bg_base=15'd5727;
            2'd2: bg_base=15'd11454;
            default: bg_base=15'd17181;
        endcase
    end
    wire [14:0] bg_addr=bg_in ? (bg_base+bg_rowmul+{8'b0,bg_ax}) : 15'd0;
    `include "level1_bg_ram.vh"
    `include "level1_bg.vh"
    wire [9:0] rx=x-ax,ry=y-ay,wx=x-bx,wy=y-by;
    wire [23:0] red,blue;
    temple_sprite r(rx[3:0],ry[3:0],1'b0,face[0],ma,anim[3],red);
    temple_sprite b(wx[3:0],wy[3:0],1'b1,face[1],mb,anim[3],blue);
    wire [4:0] brick=x[4:0]^{y[4],4'b0};
    wire [3:0] row=y[3:0];
    wire [3:0] wave=x[3:0]+{anim[4:3],2'b00};
    wire [4:0] block_u=x[4:0]^{y[3],4'b0};
    // The centre ramp is sampled at the same body-centre column as physics.
    // The basin bank stops at the water slab's left face (x=446) so the plank
    // butts against the slab instead of painting across it.
    wire [9:0] rtop=(x>=10'd374 && x<=10'd398) ? ramp_y(x+10'd8) :
                     (x>=10'd416 && x<10'd446) ? ramp_y(x) : 10'd0;
    wire [9:0] sboard=(x>=10'd160 && x<=10'd352) ? seesaw_y(x,tilt_mag,tilt_neg) : 10'd0;
    wire [6:0] ps_h=sw_h(tilt_mag);
    wire [9:0] ps_left=10'd256-{3'b0,ps_h};
    wire [9:0] ps_len={2'b0,ps_h,1'b0}+10'd1;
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
    // Beveled-emboss platform (8 px thick): dark contour, lit top row,
    // graded body, thick shadow edge, bright accent line, 8 px beveled end
    // caps, recessed reinforcement panel and 2x2 rivets with a bright
    // top-left pixel.  purple=0 is the wooden seesaw board, purple=1 the
    // water elevator (same slot order, level one wood/purple palettes).
    function [23:0] plat_px;
        input [9:0] u;
        input [9:0] len;
        input [3:0] v;
        input purple;
        reg [23:0] c_out,c_hi,c_top,c_body,c_mid,c_deep,c_acc,c_clam,c_chigh,
                   c_panel,c_rdark,c_rbright;
        reg [9:0] cap,pin;
        begin
            if(purple) begin
                c_out=24'h191322; c_hi=24'hf8e5ff; c_top=24'he0b8ff; c_body=24'h7b5da4;
                c_mid=24'h574178; c_deep=24'h37294f; c_acc=24'hc46be8;
                c_clam=24'hf4d9ff; c_chigh=24'hf8e5ff; c_panel=24'h38294f;
                c_rdark=24'h191322; c_rbright=24'hf8e5ff;
            end else begin
                c_out=24'h2e2114; c_hi=24'hffe9b0; c_top=24'he8c480; c_body=24'hb8945c;
                c_mid=24'h94774a; c_deep=24'h6b5233; c_acc=24'hf0c46a;
                c_clam=24'hffe0a0; c_chigh=24'hfff3d0; c_panel=24'h5c4428;
                c_rdark=24'h2e2114; c_rbright=24'hfff1c6;
            end
            plat_px=24'h0;
            cap=(len>=10'd48) ? 10'd8 : 10'd6;
            pin=cap+10'd3;
            if(u<len && v<4'd8) begin
                // 2 px chamfer on all four corners.
                if(!((u+v<2) || ((len-1-u)+v<2) ||
                     (u+7-v<2) || ((len-1-u)+7-v<2))) begin
                    case(v)
                        4'd0: plat_px=c_hi;
                        4'd1: plat_px=c_top;
                        4'd2: plat_px=c_body;
                        4'd3: plat_px=c_mid;
                        4'd4: plat_px=c_deep;
                        4'd5: plat_px=c_out;
                        4'd6: plat_px=c_acc;
                        default: plat_px=c_out;
                    endcase
                    if(u==10'd0 || u==len-10'd1 || v==4'd7) plat_px=c_out;
                    if(u<cap) begin
                        case(v)
                            4'd0: plat_px=(u<=10'd2) ? c_chigh : c_clam;
                            4'd1: plat_px=(u<=10'd2) ? c_chigh : c_clam;
                            4'd2: plat_px=(u<=10'd1) ? c_clam : c_top;
                            4'd3: plat_px=c_body;
                            4'd4: plat_px=c_mid;
                            4'd5: plat_px=c_out;
                            default: ;
                        endcase
                        if(u==10'd0) plat_px=c_out;
                    end else if(u>=len-cap) begin
                        case(v)
                            4'd0: plat_px=c_clam;
                            4'd1: plat_px=c_top;
                            4'd2: plat_px=c_body;
                            4'd3: plat_px=c_mid;
                            4'd4: plat_px=c_deep;
                            4'd5: plat_px=c_out;
                            default: ;
                        endcase
                        if(u==len-10'd1) plat_px=c_out;
                    end else if(u>=pin && u<len-pin && v>=4'd1 && v<=4'd5) begin
                        case(v)
                            4'd1: plat_px=c_top;
                            4'd2: plat_px=c_body;
                            4'd3: plat_px=c_mid;
                            4'd4: plat_px=c_deep;
                            default: plat_px=c_panel;
                        endcase
                        if(u==pin || u==len-pin-10'd1) plat_px=c_deep;
                        if(len>=10'd48) begin
                            if((u[3:0]==4'd12 || u[3:0]==4'd13) && (v==4'd2 || v==4'd3)) begin
                                plat_px=c_rdark;
                                if(u[3:0]==4'd12 && v==4'd2) plat_px=c_rbright;
                            end
                        end else if((u==10'd9 || u==10'd10 || u==10'd19 || u==10'd20) &&
                                    (v==4'd2 || v==4'd3)) begin
                            plat_px=c_rdark;
                            if((u==10'd9 || u==10'd19) && v==4'd2) plat_px=c_rbright;
                        end
                    end
                end
            end
        end
    endfunction
    // Beveled pressure plate: contoured top-highlight, lit face with dark
    // tread groove, body with side rivets, bright/dark front faces and a
    // bottom shadow, plus a 7 px wide tapering down-chevron.  Pressed plates
    // sink 2 px (9 -> 7 rows), drop the top highlight to the lit face and
    // keep the chevron on two rows.
    function [23:0] button_px;
        input [5:0] u;
        input [3:0] v;
        input [5:0] w;
        input pressed;
        input green;
        reg [23:0] c_out,c_shadow,c_fhi,c_fd,c_body,c_face,c_hi,c_groove,c_rivet,c_icon;
        reg [5:0] cx;
        begin
            if(green) begin
                c_out=24'h07140d; c_shadow=24'h0c2e18; c_fhi=24'h1f6a33; c_fd=24'h144527;
                c_body=24'h2f8f43; c_face=24'h63d16b; c_hi=24'hd6ffd8; c_groove=24'h144527;
                c_rivet=24'ha6f2a8; c_icon=24'hf3fff3;
            end else begin
                c_out=24'h3a2110; c_shadow=24'h6f3c10; c_fhi=24'hc9761c; c_fd=24'ha85e16;
                c_body=24'he79a2c; c_face=24'hffc24a; c_hi=24'hffe9a8; c_groove=24'ha85e16;
                c_rivet=24'hfff1c6; c_icon=24'hfffbe8;
            end
            cx=(w-6'd1)>>1;
            button_px=24'h0;
            if(u<w) begin
                if(!pressed) begin
                    if(v<4'd9) begin
                        case(v)
                            4'd0: begin
                                button_px=c_hi;
                                if(u<6'd2 || u>=w-6'd2) button_px=c_out;
                            end
                            4'd1: begin
                                button_px=(u==6'd0 || u==w-6'd1) ? c_out :
                                    ((u+6'd4>=cx && u<=cx+6'd4) ? c_groove : c_face);
                                if((u+6'd3>=cx && u<=cx-6'd2) || (u>=cx+6'd2 && u<=cx+6'd3))
                                    button_px=c_icon;
                            end
                            4'd2: begin
                                button_px=(u==6'd0 || u==w-6'd1) ? c_out : c_body;
                                if(u==6'd3 || u==6'd4 || u==w-6'd5 || u==w-6'd4) button_px=c_rivet;
                                if(u==6'd3 || u==w-6'd5) button_px=c_hi;
                                if((u+6'd2>=cx && u<=cx-6'd1) || (u>=cx+6'd1 && u<=cx+6'd2))
                                    button_px=c_icon;
                            end
                            4'd3: begin
                                button_px=(u==6'd0 || u==w-6'd1) ? c_out : c_body;
                                if(u==6'd3 || u==6'd4 || u==w-6'd5 || u==w-6'd4) button_px=c_rivet;
                                if(u+6'd1>=cx && u<=cx+6'd1) button_px=c_icon;
                            end
                            4'd4: button_px=(u==6'd0 || u==w-6'd1) ? c_out : c_body;
                            4'd5: button_px=(u==6'd0 || u==w-6'd1) ? c_out : c_fhi;
                            4'd6: button_px=(u==6'd0 || u==w-6'd1) ? c_out : c_fd;
                            4'd7: button_px=(u==6'd0 || u==w-6'd1) ? c_out : c_shadow;
                            default: button_px=c_out;
                        endcase
                    end
                end else begin
                    if(v<4'd7) begin
                        case(v)
                            4'd0: begin
                                if(u<6'd2 || u>=w-6'd2) button_px=c_out;
                                else if(u+6'd4>=cx && u<=cx+6'd4) button_px=c_groove;
                                else button_px=c_face;
                                if((u+6'd3>=cx && u<=cx-6'd2) || (u>=cx+6'd2 && u<=cx+6'd3))
                                    button_px=c_icon;
                            end
                            4'd1: begin
                                button_px=(u==6'd0 || u==w-6'd1) ? c_out : c_body;
                                if(u==6'd3 || u==6'd4 || u==w-6'd5 || u==w-6'd4) button_px=c_rivet;
                                if(u==6'd3 || u==w-6'd5) button_px=c_hi;
                                if((u+6'd2>=cx && u<=cx-6'd1) || (u>=cx+6'd1 && u<=cx+6'd2))
                                    button_px=c_icon;
                            end
                            4'd2: begin
                                button_px=(u==6'd0 || u==w-6'd1) ? c_out : c_body;
                                if(u==6'd3 || u==6'd4 || u==w-6'd5 || u==w-6'd4) button_px=c_rivet;
                            end
                            4'd3: button_px=(u==6'd0 || u==w-6'd1) ? c_out : c_fhi;
                            4'd4: button_px=(u==6'd0 || u==w-6'd1) ? c_out : c_fd;
                            4'd5: button_px=(u==6'd0 || u==w-6'd1) ? c_out : c_shadow;
                            default: button_px=c_out;
                        endcase
                    end
                end
            end
        end
    endfunction
    // 24x27 floor lever, one pixel table per row (left to right).
    function [95:0] lever_row;
        input [4:0] v;
        begin
            case(v)
                5'd0: lever_row = 96'h000000000000000011111000;
                5'd1: lever_row = 96'h000000000000000188888100;
                5'd2: lever_row = 96'h000000000000001899877710;
                5'd3: lever_row = 96'h000000000000001898777710;
                5'd4: lever_row = 96'h000000000000001888887710;
                5'd5: lever_row = 96'h000000000000001877777710;
                5'd6: lever_row = 96'h000000000000001877777710;
                5'd7: lever_row = 96'h000000000000001877777710;
                5'd8: lever_row = 96'h000000000000000177777100;
                5'd9: lever_row = 96'h000000000000000155571000;
                5'd10: lever_row = 96'h000000000000000155670000;
                5'd11: lever_row = 96'h000000000000001556770000;
                5'd12: lever_row = 96'h000000000000015556700000;
                5'd13: lever_row = 96'h000000000000015567100000;
                5'd14: lever_row = 96'h000000000000155677000000;
                5'd15: lever_row = 96'h000000000001555670000000;
                5'd16: lever_row = 96'h000000001111556710000000;
                5'd17: lever_row = 96'h000000001885556700000000;
                5'd18: lever_row = 96'h000000001A55567100000000;
                5'd19: lever_row = 96'h000001111A55677111100000;
                5'd20: lever_row = 96'h000001221AAAAAA144100000;
                5'd21: lever_row = 96'h000001223333333444100000;
                5'd22: lever_row = 96'h011111223333333444111110;
                5'd23: lever_row = 96'h012222222222222222333310;
                5'd24: lever_row = 96'h012233333333333333344410;
                5'd25: lever_row = 96'h012233333333333333344410;
                5'd26: lever_row = 96'h011111111111111111111110;
                default: lever_row = 96'h0;
            endcase
        end
    endfunction
    function [23:0] lever_col;
        input [3:0] k;
        begin
            case(k)
                4'h1: lever_col=24'h18081f; // outline
                4'h2: lever_col=24'hc3bda5; // stone lit
                4'h3: lever_col=24'h8f8a75; // stone body
                4'h4: lever_col=24'h575448; // stone shade
                4'h5: lever_col=24'hf2c4ff; // arm highlight
                4'h6: lever_col=24'hcc66e2; // arm body
                4'h7: lever_col=24'ha338ad; // arm shade / grip body
                4'h8: lever_col=24'hf0a8ff; // grip lit / pivot lit
                4'h9: lever_col=24'hfff0ff; // white highlight
                4'hA: lever_col=24'h6e2584; // pivot shade
                default: lever_col=24'h0;
            endcase
        end
    endfunction
    function [23:0] lever_px;
        input [4:0] u;
        input [4:0] v;
        reg [95:0] r,sh;
        reg [6:0] shamt;
        begin
            r=lever_row(v);
            shamt=(7'd23-{2'b0,u})<<2;
            sh=r>>shamt;
            lever_px=lever_col(sh[3:0]);
        end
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
    reg [23:0] sp;
    reg [9:0] lx2;
    always @* begin
        // Workshop backdrop: wall/frame plus the block-RAM alcove tile.
        rgb=bg_px(x,y,bg_tile,anim[4]);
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
        // Moving seesaw plank: beveled-emboss wooden platform.  Fixed ramps
        // (centre slope and basin bank) keep their original wood shading.
        if(sboard!=10'd0 && y>=sboard && y<sboard+10'd8) begin
            sp=plat_px(x-ps_left,ps_len,y-sboard,1'b0);
            if(sp!=24'h0) rgb=sp;
        end else if(rtop!=10'd0 && y>=rtop && y<rtop+{5'b0,ry_h}) begin
            rgb=(x[5]^y[4]) ? 24'h8f7a4d : 24'h9c8355;
            if(y<rtop+2) rgb=24'hf8d482;
            else if(y==rtop+2) rgb=24'hcaa463;
            else if(y>=rtop+{5'b0,ry_h}-10'd1) rgb=24'h3d2f1d;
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
        // Floor plates: embossed buttons in the green palette; both open the
        // same green gate.  They sink 2 px and drop their highlight while pressed.
        if(x>=PADY_L && x<PADY_R && y>=(yellow_pad ? 10'd217 : 10'd215) && y<MID) begin
            sp=button_px(x-PADY_L,y-(yellow_pad ? 10'd217 : 10'd215),
                         PADY_R-PADY_L,yellow_pad,1'b1);
            if(sp!=24'h0) rgb=sp;
        end
        if(x>=PADG_L && x<PADG_R && y>=(green_pad ? 10'd85 : 83) && y<L2Y) begin
            sp=button_px(x-PADG_L,y-(green_pad ? 10'd85 : 10'd83),
                         PADG_R-PADG_L,green_pad,1'b1);
            if(sp!=24'h0) rgb=sp;
        end
        // Water elevator: beveled-emboss purple platform and guide rails.
        if(x>=ELEV_X && x<ELEV_X+ELEV_W && y>=elev_y && y<elev_y+ELEV_H) begin
            sp=plat_px(x-ELEV_X,10'd30,y-{1'b0,elev_y},1'b1);
            if(sp!=24'h0) rgb=sp;
        end
        if((x==ELEV_X-1 || x==ELEV_X+ELEV_W) && y>=ELEV_TOP && y<=ELEV_LOW+ELEV_H && y[2:0]<4)
            rgb=y[2] ? 24'h3a2b52 : 24'h8e6ab4;
        // Floor lever: 24x27 beveled rock-base lever with a purple arm and
        // grip (matches the purple lift it controls); pulled = mirrored.
        if(x>=10'd465 && x<10'd489 && y>=10'd429 && y<10'd456) begin
            lx2=elev_up ? (x-10'd465) : (10'd488-x);
            sp=lever_px(lx2[4:0],y-10'd429);
            if(sp!=24'h0) rgb=sp;
        end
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
