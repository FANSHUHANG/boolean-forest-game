`timescale 1ns/1ps
module render(input [9:0] x,y,ax,bx,box_x, input [8:0] ay,by,box_y,
              input door,input [2:0] state,input [6:0] seconds,input bars,
              input [1:0] selected,input [1:0] motion_a,motion_b,input anim_frame,
              input face_a,face_b,input [1:0] level_id,input [5:0] size_a,size_b,
              input [8:0] lift_y,input gem_r,gem_b, output reg [23:0] rgb);
    wire [23:0] level1_rgb;
    render_level1_original level1_scene(x,y,ax,bx,box_x,ay,by,box_y,door,
        state,seconds,1'b0,selected,motion_a,motion_b,anim_frame,face_a,face_b,level1_rgb);
    wire [23:0] level3_rgb;
    render_level3_temple level3_scene(x,y,ax,bx,ay,by,state,seconds,bars,
        motion_a,motion_b,anim_frame,face_a,face_b,size_a,size_b,lift_y,gem_r,gem_b,level3_rgb);
    wire [9:0] dx=x-ax,dy=y-ay,ex=x-bx,ey=y-by;
    wire pa=dx<(16+size_a) && dy<(16+size_a);
    wire pb=ex<(16+size_b) && ey<(16+size_b);
    // Identical nearest-neighbor mapping on both axes for every square size.
    // Fixed comparison thresholds avoid a variable divider in the pixel path.
    function [3:0] sprite_coord(input [5:0] offset,input [5:0] width);
        integer i;
        begin
            sprite_coord=0;
            for(i=1;i<16;i=i+1)
                if({offset,4'b0}>=i*width) sprite_coord=i;
        end
    endfunction
    wire [5:0] width_a=6'd16+size_a,width_b=6'd16+size_b;
    wire [3:0] sax=sprite_coord(dx[5:0],width_a), say=sprite_coord(dy[5:0],width_a);
    wire [3:0] sbx=sprite_coord(ex[5:0],width_b), sby=sprite_coord(ey[5:0],width_b);
    wire oa,ob; wire [23:0] ca,cb;
    player_sprite sprite_a(sax,say,motion_a,anim_frame,face_a,1'b0,oa,ca);
    player_sprite sprite_b(sbx,sby,motion_b,anim_frame,face_b,1'b1,ob,cb);
    wire [7:0] ridge=x[8] ? ~x[7:0]:x[7:0];
    wire [7:0] nearer=x[7:0]+8'd52;
    wire [6:0] hill=nearer[7] ? nearer[6:0]:~nearer[6:0];
    wire [9:0] sunx=x>395 ? x-395:395-x, suny=y>164 ? y-164:164-y;
    wire [9:0] bar_end=50+{seconds,2'b0};
    wire press_plus=(ay+(16+size_a)==448 && ax+(8+(size_a>>1))>=224 && ax+(8+(size_a>>1))<256) ||
                    (by+(16+size_b)==448 && bx+(8+(size_b>>1))>=224 && bx+(8+(size_b>>1))<256);
    wire press_minus=(ay+(16+size_a)==448 && ax+(8+(size_a>>1))>=160 && ax+(8+(size_a>>1))<192) ||
                     (by+(16+size_b)==448 && bx+(8+(size_b>>1))>=160 && bx+(8+(size_b>>1))<192);
    wire plate_minus=x>=160 && x<192, plate_plus=x>=224 && x<256;
    wire plate=plate_minus || plate_plus;
    wire [4:0] u=x[4:0];
    wire pressed=plate_minus ? press_minus : press_plus;
    wire upper_pressed=(ay+(16+size_a)==344 && ax<432 && ax+(16+size_a)>400) ||
                       (by+(16+size_b)==344 && bx<432 && bx+(16+size_b)>400);
    function [34:0] glyph(input [7:0] ch);
        case(ch)
          "A": glyph=35'b01110_10001_10001_11111_10001_10001_10001;
          "C": glyph=35'b01110_10001_10000_10000_10000_10001_01110;
          "D": glyph=35'b11110_10001_10001_10001_10001_10001_11110;
          "E": glyph=35'b11111_10000_10000_11110_10000_10000_11111;
          "G": glyph=35'b01110_10001_10000_10111_10001_10001_01110;
          "I": glyph=35'b11111_00100_00100_00100_00100_00100_11111;
          "L": glyph=35'b10000_10000_10000_10000_10000_10000_11111;
          "M": glyph=35'b10001_11011_10101_10101_10001_10001_10001;
          "N": glyph=35'b10001_11001_11001_10101_10011_10011_10001;
          "O": glyph=35'b01110_10001_10001_10001_10001_10001_01110;
          "P": glyph=35'b11110_10001_10001_11110_10000_10000_10000;
          "R": glyph=35'b11110_10001_10001_11110_10100_10010_10001;
          "S": glyph=35'b01111_10000_10000_01110_00001_00001_11110;
          "T": glyph=35'b11111_00100_00100_00100_00100_00100_00100;
          "U": glyph=35'b10001_10001_10001_10001_10001_10001_01110;
          "V": glyph=35'b10001_10001_10001_10001_10001_01010_00100;
          "W": glyph=35'b10001_10001_10001_10101_10101_10101_01010;
          "Y": glyph=35'b10001_10001_01010_00100_00100_00100_00100;
          "1": glyph=35'b00100_01100_00100_00100_00100_00100_01110;
          "2": glyph=35'b01110_10001_00001_00010_00100_01000_11111;
          "3": glyph=35'b11110_00001_00001_01110_00001_00001_11110;
          default:glyph=0;
        endcase
    endfunction

    wire [87:0] label_text=state==1 ? "READY      " : state==4 ? "WIN        " :
                            state==5 ? "LOST       " : "           ";
    wire [9:0] tx=x-(state==1 ? 246 : state==4 ? 278 : 262),ty=y-64;
    wire [34:0] bitmap=glyph(label_text[87-tx[8:5]*8 -: 8]);
    wire ink=tx<352 && tx[4:0]<20 && ty<28 && bitmap[34-ty[4:2]*5-tx[4:2]];
    always @* begin
        rgb = y<96 ? 24'h192046 : y<160 ? 24'h353366 :
              y<208 ? 24'h714775 : y<240 ? 24'hb7637c : 24'hff956e;
        if (y<160 && x[5:0]=={y[6:4],3'd5} && y[4:0]==x[9:5]) rgb=24'hfff6dd;
        if (sunx<46 && suny<46 && sunx+suny<64 && (y<173 || y[2:0]!=0))
            rgb=24'hffdb96;
        if (y>192+(ridge>>1)) rgb=24'h453867;
        if (y>262+hill) rgb=24'h282852;
        if (y>340+(ridge>>2)) rgb=24'h171c39;

        if(y>=448) begin
            rgb=y<451 ? 24'h83efd5 : y<455 ? 24'h338c8b : 24'h303354;
            if((x[4:0]==0 || y[4:0]==31) && y>=455) rgb=24'h12152b;
        end
        if((x<32 || x>=608 || y<32) && y>=40 && y<448) rgb=24'h171c39;
        if(((x>=288 && x<480) || (x>=544 && x<608)) && y>=344 && y<360) begin
            rgb=y<347 ? 24'h9bf4d2 : y<351 ? 24'h309795 : 24'h234268;
            if(y>=351 && x[3:0]==0) rgb=24'h19345a;
        end
        // Recessed button bases and clearly separated + / - symbol plaques.
        if(plate && y>=444 && y<448) rgb=24'hf4ce91;
        if(plate && u>=5 && u<27 && y>=(pressed ? 444 : 440) && y<447)
            rgb=(u==5 || u==26) ? 24'h8d3c55 : pressed ? 24'hce6474 : 24'hff817f;
        if(plate && u>=8 && u<24 && y>=413 && y<430) begin
            rgb=(u==8 || u==23 || y==413 || y==429) ? 24'had789d : 24'h272442;
            if((u>=11 && u<=20 && y>=420 && y<=422) ||
               (plate_plus && u>=15 && u<=17 && y>=416 && y<=426)) rgb=24'hffe5bb;
        end
        // High switch has an upward arrow, the elevator has two guides.
        if(x>=400 && x<432 && y>=340 && y<344) rgb=24'hf4ce91;
        if(x>=404 && x<428 && y>=(upper_pressed ? 340 : 336) && y<343)
            rgb=upper_pressed ? 24'hffcf84 : 24'hcb7898;
        if(x>=412 && x<=420 && y>=319 && y<=322) rgb=24'hffe5bb;
        if(x>=415 && x<=417 && y>=317 && y<=330) rgb=24'hffe5bb;
        if((x==486 || x==537) && y>=344 && y<456 && y[2:0]<4) rgb=24'h596080;
        if(x>=480 && x<544 && y>=lift_y && y<lift_y+8) begin
            rgb=y<lift_y+3 ? 24'h9bf4d2 : 24'h234268;
            if(y>=lift_y+3 && x[3:0]==0) rgb=24'h19345a;
        end
        // Separate red and blue doors. Their 32px bays match the exit tests.
        if(x>=544 && x<608 && y>=300 && y<344) begin
            rgb=24'h242440;
            if(x[4:0]<3 || x[4:0]>=29 || y<303)
                rgb=x<576 ? 24'hff817f : 24'h80c9ff;
            else if(x[4:0]==4 || x[4:0]==27 || y==304)
                rgb=x<576 ? 24'ha34b68 : 24'h447bb7;
            if(x[4:0]>=23 && x[4:0]<=24 && y>=323 && y<=325) rgb=24'hffe5bb;
        end
        if(pa && oa) rgb=ca;
        if(pb && ob) rgb=cb;
        if(y>=22 && y<30 && x>=50 && x<410)
            rgb=x>=bar_end ? 24'h34385b : seconds<=10 ? 24'hff4769 : 24'h79efd1;
        if(ink) rgb=state==5 ? 24'hff7182 : 24'hfff0c9;
        if(level_id==3 && state!=0 && state!=6) rgb=level3_rgb;
        else rgb=level1_rgb;
        if(x>=640 || y>=480) rgb=0;
    end
endmodule

// Level 3 uses the existing temple palette and sprite artwork. Its geometry
// remains the original resize-and-lift layout, so this module only selects the
// shared temple primitives at the level 3 coordinates.
module render_level3_temple(input [9:0] x,y,ax,bx,input [8:0] ay,by,
              input [2:0] state,input [6:0] seconds,input bars,
              input [1:0] motion_a,motion_b,input anim_frame,input face_a,face_b,
              input [5:0] size_a,size_b,input [8:0] lift_y,input gem_r,gem_b,
              output reg [23:0] rgb);
    wire [3:0] tile;
    map_rom scenery(2'd3,x[9:5],y[8:5],tile);
    wire [9:0] dx=x-ax,dy=y-ay,ex=x-bx,ey=y-by;
    wire pa=dx<(16+size_a) && dy<(16+size_a);
    wire pb=ex<(16+size_b) && ey<(16+size_b);
    function [3:0] sprite_coord(input [5:0] offset,input [5:0] width);
        integer i;
        begin
            sprite_coord=0;
            for(i=1;i<16;i=i+1)
                if({offset,4'b0}>=i*width) sprite_coord=i;
        end
    endfunction
    wire [5:0] width_a=6'd16+size_a,width_b=6'd16+size_b;
    wire [3:0] sax=sprite_coord(dx[5:0],width_a), say=sprite_coord(dy[5:0],width_a);
    wire [3:0] sbx=sprite_coord(ex[5:0],width_b), sby=sprite_coord(ey[5:0],width_b);
    wire [23:0] ca,cb;
    temple_sprite sprite_a(sax,say,1'b0,face_a,motion_a,anim_frame,ca);
    temple_sprite sprite_b(sbx,sby,1'b1,face_b,motion_b,anim_frame,cb);
    wire oa=ca!=0, ob=cb!=0;
    wire press_plus=(ay+(16+size_a)==448 && ax+(8+(size_a>>1))>=229 && ax+(8+(size_a>>1))<250) ||
                    (by+(16+size_b)==448 && bx+(8+(size_b>>1))>=229 && bx+(8+(size_b>>1))<250);
    wire press_minus=(ay+(16+size_a)==448 && ax+(8+(size_a>>1))>=165 && ax+(8+(size_a>>1))<186) ||
                     (by+(16+size_b)==448 && bx+(8+(size_b>>1))>=165 && bx+(8+(size_b>>1))<186);
    wire plate_minus=x>=160 && x<192, plate_plus=x>=224 && x<256;
    wire plate=plate_minus || plate_plus;
    wire upper_pressed=(ay+(16+size_a)==328 && ax<432 && ax+(16+size_a)>400) ||
                       (by+(16+size_b)==328 && bx<432 && bx+(16+size_b)>400);
    wire [4:0] u=x[4:0], v=y[4:0];
    wire [4:0] brick=x[4:0]^{y[4],4'b0};
    wire [3:0] row=y[3:0];
    wire [9:0] bar_end=50+{seconds,2'b0};
    wire [6:0] minute=seconds>=60 ? seconds-60 : seconds;
    wire [3:0] tens=minute>=50 ? 5 : minute>=40 ? 4 : minute>=30 ? 3 :
                    minute>=20 ? 2 : minute>=10 ? 1 : 0;
    // Timer groups are moved to the upper-left corner; digit shape is unchanged.
    wire [3:0] digit=x<70 ? 0 : x<88 ? seconds>=60 : x<109 ? tens : minute-tens*10;
    wire [9:0] tx=x<70 ? x-52 : x<88 ? x-70 : x<109 ? x-94 : x-111;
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

    // Shared "bevel relief" platform slab (8 px tall) used by level 3:
    // dark outline, one-pixel top highlight, stepped face rows, thick lower
    // edge and bright accent line, 8 px end caps with inset panel and five
    // 2x2 rivet groups. Gold palette is for stone ledges, violet for the
    // lift driven by the purple high switch.
    function [23:0] plat_px;
        input [8:0] lx;
        input [3:0] ly;
        input [8:0] w;
        input pal;
        reg [23:0] c_out,c_top,c_r1,c_body,c_edge,c_dark,c_accent;
        reg [23:0] c_cap_hi,c_cap_br,c_cap_dk,c_cap_accent,c_glint;
        reg [23:0] c_panel,c_panel_hi,c_panel_lo,c_rivet_out;
        reg [8:0] cap_c,step,riv;
        integer i;
        begin
            if(pal) begin
                c_out=24'h191322; c_top=24'hf8e5ff; c_r1=24'he0b8ff;
                c_body=24'h7b5da4; c_edge=24'h574178; c_dark=24'h37294f;
                c_accent=24'hc46be8; c_glint=24'hf8e5ff;
                c_cap_hi=24'hf4d9ff; c_cap_br=24'hc59be8; c_cap_dk=24'h7a5a9b;
                c_cap_accent=24'h4a3566; c_panel=24'h574178;
                c_panel_hi=24'he0b8ff; c_panel_lo=24'h38294f;
                c_rivet_out=24'h191322;
            end else begin
                c_out=24'h3a2818; c_top=24'hfff7d6; c_r1=24'hffdc68;
                c_body=24'he7b447; c_edge=24'hc88a2a; c_dark=24'h9a6628;
                c_accent=24'hffb233; c_glint=24'hfff1c6;
                c_cap_hi=24'hffe6a0; c_cap_br=24'hd19a3d; c_cap_dk=24'h9a7835;
                c_cap_accent=24'h5a3d24; c_panel=24'hc88a2a;
                c_panel_hi=24'hffe6a0; c_panel_lo=24'h8c5a1f;
                c_rivet_out=24'h3a2818;
            end
            plat_px=c_out;
            if(lx>=1 && lx<=w-2) begin
                if(ly==0 && lx>=2 && lx<=w-3) plat_px=c_top;
                else if(ly==1) plat_px=c_r1;
                else if(ly==2 || ly==3) plat_px=c_body;
                else if(ly==4) plat_px=c_edge;
                else if(ly==5) plat_px=c_dark;
                else if(ly==6 && lx>=2 && lx<=w-3) plat_px=c_accent;
            end
            if(lx<=7 || lx>=w-8) begin
                cap_c=lx<=7 ? lx : (w-1-lx);
                plat_px=c_out;
                if(ly==1 && cap_c>=1 && cap_c<=6) plat_px=c_cap_hi;
                if(ly==2 || ly==3) begin
                    if(cap_c>=1 && cap_c<=2) plat_px=c_cap_br;
                    else if(cap_c>=3 && cap_c<=6) plat_px=c_cap_dk;
                end
                if((ly==4 || ly==5) && cap_c>=1 && cap_c<=6) plat_px=c_cap_dk;
                if(ly==6 && cap_c>=3 && cap_c<=6) plat_px=c_cap_accent;
                if((ly==3 || ly==4) && cap_c>=4 && cap_c<=5) plat_px=c_glint;
            end
            if(lx>=13 && lx<=w-14 && ly>=1 && ly<=5) begin
                plat_px=c_panel;
                if(ly==1) plat_px=c_panel_hi;
                if(ly==5) plat_px=c_panel_lo;
            end
            step=(w-9'd34)>>2;
            for(i=0;i<5;i=i+1) begin
                riv=9'd17+step*i;
                if((ly==3 || ly==4) && (lx==riv || lx==riv+1'b1)) begin
                    plat_px=c_rivet_out;
                    if(ly==3 && lx==riv) plat_px=c_glint;
                end
            end
        end
    endfunction

    // Dark foundation under the 16 px stone ledges; the visible top 8 px are
    // the same bevel slab used for every level-3 platform.
    function [23:0] plat_base_px;
        input [8:0] lx;
        input [3:0] ly;
        input [8:0] w;
        input pal;
        reg [23:0] b_lip,b_face,b_edge,b_bottom;
        begin
            if(pal) begin
                b_lip=24'h1b1324; b_face=24'h241a30;
                b_edge=24'h120d19; b_bottom=24'h0b0810;
            end else begin
                b_lip=24'h2b1c12; b_face=24'h3a2818;
                b_edge=24'h1d130c; b_bottom=24'h110b07;
            end
            plat_base_px=b_face;
            if(ly==0) plat_base_px=b_edge;
            else if(ly>=1 && ly<=5) begin
                plat_base_px=b_face;
                if(lx[3:0]==0) plat_base_px=b_edge;
                else if(lx[3:0]==1 && ly>=2 && ly<=4) plat_base_px=b_lip;
            end else if(ly==6) plat_base_px=b_edge;
            else plat_base_px=b_bottom;
            if(lx==0 || lx==w-1) plat_base_px=b_bottom;
        end
    endfunction

    // Level-3 floor button: 21x7 bevel pedal centred in its original 32 px
    // slot. Plus/minus plaques above stay untouched; only the pedal body uses
    // the standard compact bevel format (pressed = upper 2 rows sink away).
    function [23:0] btn_px;
        input [4:0] lx;
        input [4:0] ly;
        input pressed;
        begin
            btn_px=24'h2b1618;
            if(!pressed) begin
                if(ly==0 && lx>=2 && lx<=18) btn_px=24'hfff0c6;
                if(ly==1) begin
                    if(lx>=1 && lx<=19) btn_px=24'hffb347;
                    if(lx>=6 && lx<=14) btn_px=24'hb35a1a;
                    if((lx>=7 && lx<=8) || (lx>=12 && lx<=13)) btn_px=24'hfff6dd;
                end
                if(ly==2) begin
                    if(lx>=1 && lx<=19) btn_px=24'hff9424;
                    if((lx>=3 && lx<=4) || (lx>=16 && lx<=17)) btn_px=24'hffd28a;
                    if((lx>=8 && lx<=9) || (lx>=11 && lx<=12)) btn_px=24'hfff6dd;
                end
                if(ly==3) begin
                    if(lx>=1 && lx<=19) btn_px=24'he8781c;
                    if((lx>=3 && lx<=4) || (lx>=16 && lx<=17)) btn_px=24'hffd28a;
                    if(lx>=9 && lx<=11) btn_px=24'hfff6dd;
                end
                if(ly==4 && lx>=1 && lx<=19) btn_px=24'hb8531c;
                if(ly==5 && lx>=1 && lx<=19) btn_px=24'h7d3318;
                if(ly==6 && lx>=2 && lx<=18) btn_px=24'h3d1914;
            end else begin
                if(ly==2 && lx>=2 && lx<=18) btn_px=24'hffb347;
                if(ly==3) begin
                    if(lx>=1 && lx<=19) btn_px=24'he8781c;
                    if(lx>=6 && lx<=14) btn_px=24'h8f3f16;
                    if((lx>=3 && lx<=4) || (lx>=16 && lx<=17)) btn_px=24'hffd28a;
                    if((lx>=7 && lx<=9) || (lx>=11 && lx<=13)) btn_px=24'hfff6dd;
                end
                if(ly==4) begin
                    if(lx>=1 && lx<=19) btn_px=24'hb8531c;
                    if(lx>=6 && lx<=14) btn_px=24'h6e2f14;
                    if(lx>=9 && lx<=11) btn_px=24'hfff6dd;
                end
                if(ly==5 && lx>=1 && lx<=19) btn_px=24'h7d3318;
                if(ly==6 && lx>=2 && lx<=18) btn_px=24'h3d1914;
            end
        end
    endfunction

    // The high switch uses the purple palette of the lift it controls, now as
    // the same 21x7 bevel pedal with a compact upward arrow built into it.
    function [23:0] switch_px;
        input [4:0] lx;
        input [4:0] ly;
        input pressed;
        begin
            switch_px=24'h18081f;
            if(!pressed) begin
                if(ly==0 && lx>=2 && lx<=18) switch_px=24'hf2c4ff;
                if(ly==1) begin
                    if(lx>=1 && lx<=19) switch_px=24'hcc66e2;
                    if(lx==10) switch_px=24'hfff0ff;
                end
                if(ly==2) begin
                    if(lx>=1 && lx<=19) switch_px=24'ha338ad;
                    if((lx>=3 && lx<=4) || (lx>=16 && lx<=17)) switch_px=24'hf0a8ff;
                    if(lx>=9 && lx<=11) switch_px=24'hfff0ff;
                end
                if(ly==3) begin
                    if(lx>=1 && lx<=19) switch_px=24'h8e2da4;
                    if((lx>=3 && lx<=4) || (lx>=16 && lx<=17)) switch_px=24'hf0a8ff;
                    if(lx>=8 && lx<=12) switch_px=24'hfff0ff;
                end
                if(ly==4) begin
                    if(lx>=1 && lx<=19) switch_px=24'h6e2584;
                    if(lx>=9 && lx<=11) switch_px=24'hfff0ff;
                end
                if(ly==5) begin
                    if(lx>=1 && lx<=19) switch_px=24'h4a1658;
                    if(lx>=9 && lx<=11) switch_px=24'hfff0ff;
                end
                if(ly==6 && lx>=2 && lx<=18) switch_px=24'h31103a;
            end else begin
                if(ly==2 && lx>=2 && lx<=18) switch_px=24'hcc66e2;
                if(ly==3) begin
                    if(lx>=1 && lx<=19) switch_px=24'ha338ad;
                    if((lx>=3 && lx<=4) || (lx>=16 && lx<=17)) switch_px=24'hf0a8ff;
                    if(lx==10) switch_px=24'hfff0ff;
                end
                if(ly==4) begin
                    if(lx>=1 && lx<=19) switch_px=24'h6e2584;
                    if(lx>=9 && lx<=11) switch_px=24'hfff0ff;
                end
                if(ly==5) begin
                    if(lx>=1 && lx<=19) switch_px=24'h4a1658;
                    if(lx>=8 && lx<=12) switch_px=24'hfff0ff;
                end
                if(ly==6 && lx>=2 && lx<=18) switch_px=24'h31103a;
            end
        end
    endfunction

    // Level-3 exit doors use the same bevel-relief language as the platforms
    // and buttons: 1 px dark outline, bright top/left bevel, stepped face rows,
    // dark right/bottom, inset panels, handle and tiny cap rivets. Each 32x44
    // bay keeps the original two team colors (orange for A, cyan for B).
    function [23:0] door_px;
        input [5:0] lx,ly;
        input blue;
        reg [23:0] outl,hi,hi2,mid,base,base2,dark,deep,recess,panel_hi,panel_dark;
        begin
            if(blue) begin
                outl=24'h13232e; hi=24'hb8f8ff; hi2=24'h8beaff; mid=24'h64c7d6;
                base=24'h438da0; base2=24'h397e91; dark=24'h2a5668; deep=24'h1c3647;
                recess=24'h18262f; panel_hi=24'h79e8f0; panel_dark=24'h263c54;
            end else begin
                outl=24'h2e1a15; hi=24'hffd28a; hi2=24'hffb65f; mid=24'hf08a50;
                base=24'hd56c45; base2=24'hbd5940; dark=24'h8e443c; deep=24'h5c2d2a;
                recess=24'h2b1a1e; panel_hi=24'hff9b55; panel_dark=24'h603b39;
            end
            door_px=outl;
            if(ly>=1 && ly<=7 && lx>=1 && lx<=30) begin
                if(ly==1) door_px=hi;
                else if(ly==2) door_px=hi2;
                else if(ly==3) door_px=mid;
                else if(ly==4) door_px=base;
                else if(ly==5) door_px=base2;
                else if(ly==6) door_px=dark;
                else door_px=deep;
            end
            if(ly>=8 && ly<=39 && lx>=1 && lx<=6) begin
                if(lx==1) door_px=hi;
                else if(lx==2) door_px=hi2;
                else if(lx==3) door_px=mid;
                else if(lx==4) door_px=base;
                else if(lx==5) door_px=base2;
                else door_px=deep;
            end
            if(ly>=8 && ly<=39 && lx>=25 && lx<=30) begin
                if(lx==25) door_px=deep;
                else if(lx==26) door_px=dark;
                else if(lx==27) door_px=base2;
                else if(lx==28) door_px=base;
                else if(lx==29) door_px=dark;
                else door_px=deep;
            end
            if(ly>=40 && ly<=42 && lx>=1 && lx<=30) begin
                if(ly==40) door_px=hi2;
                else if(ly==41) door_px=base2;
                else door_px=dark;
            end
            if(lx>=7 && lx<=24 && ly>=8 && ly<=39) begin
                door_px=recess;
                if(lx==7 || ly==8) door_px=deep;
                if(lx==24 || ly==39) door_px=panel_dark;
            end
            if(lx>=8 && lx<=23 && ly>=9 && ly<=38) begin
                door_px=base2;
                if(ly==9 || lx==8) door_px=panel_hi;
                if(lx==23 || ly==38) door_px=panel_dark;
                if((lx==15 || lx==16) && ly!=9 && ly!=38) door_px=base;
                if(lx>=10 && lx<=21 && ly>=12 && ly<=20) begin
                    door_px=recess;
                    if(lx==10 || ly==12) door_px=deep;
                    if(lx==21 || ly==20) door_px=panel_dark;
                    if(lx>=14 && lx<=17 && ly>=14 && ly<=18) door_px=dark;
                end
                if(lx>=10 && lx<=21 && ly>=23 && ly<=34) begin
                    door_px=recess;
                    if(lx==10 || ly==23) door_px=deep;
                    if(lx==21 || ly==34) door_px=panel_dark;
                    if(lx>=14 && lx<=17 && ly>=26 && ly<=32) door_px=dark;
                end
                if(lx>=20 && lx<=21 && ly>=26 && ly<=29) door_px=24'hffe5bb;
                if(lx==19 && ly>=27 && ly<=29) door_px=dark;
            end
            if(((lx>=4 && lx<=5) || (lx>=27 && lx<=28)) && ly>=3 && ly<=4) begin
                door_px=outl;
                if(ly==3 && (lx==4 || lx==27)) door_px=24'hfff1c6;
            end
        end
    endfunction

    wire [9:0] ledge_lx=x>=544 ? x-544 : x-288;
    wire [9:0] door_lx=x>=576 ? x-576 : x-544;
    wire [5:0] door_ly=y-284;
    wire door_blue=x>=576;
    wire [8:0] ledge_w=x>=544 ? 9'd64 : 9'd192;
    wire ledge_px=((x>=288 && x<480) || (x>=544 && x<608)) && y>=328 && y<344;
    wire [3:0] ledge_ly=y-328;
    wire [4:0] pad_lx=u-5'd5;
    wire [4:0] pad_ly=y-9'd441;
    wire pad_px=plate && u>=5 && u<=25 && y>=441 && y<448;
    wire pad_pressed=plate_minus ? press_minus : press_plus;
    wire sw_px=x>=405 && x<426 && y>=321 && y<328;
    wire [4:0] sw_lx=x-9'd405;
    wire [4:0] sw_ly=y-9'd321;
    wire [9:0] lift_lx=x-480;
    wire [3:0] lift_ly=y-lift_y;
    wire lift_px=x>=480 && x<544 && y>=lift_y && y<lift_y+8;
    // One red gem on the raised ledge and one blue gem on the floor, each
    // centred 16 px above its walking surface like the level-two gems.
    wire [9:0] grx=x<328 ? 10'd328-x : x-10'd328;
    wire [9:0] gry=y<312 ? 10'd312-y : y-10'd312;
    wire [9:0] gbx=x<392 ? 10'd392-x : x-10'd392;
    wire [9:0] gby=y<432 ? 10'd432-y : y-10'd432;

    always @* begin
        // Same recessed masonry used by temple_view.
        rgb=y<96 ? 24'h36381d : y<288 ? 24'h2c3019 : 24'h272a17;
        if(x[6]^y[5]) rgb=rgb+24'h030301;
        if(brick==0 || row==0) rgb=rgb-24'h090905;
        else if(row==1) rgb=rgb+24'h030302;

        // Temple masonry uses the same alternating sandstone blocks as level two.
        if(tile==1) begin
            rgb=(x[5]^y[4]) ? 24'h897045 : 24'h967c50;
            if(row[2:0]==0 || brick==0) rgb=24'h58462d;
            else if(row[2:0]==1 || brick==1) rgb=24'hb69a60;
            if(y<34 || y>=448) rgb=24'h645335;
            if(brick==0 || row==0) rgb=24'h312a1e;
        end
        // Level-3 platforms use the shared bevel-relief slab format: a 21 px
        // end-capped top plate with inset panel and rivets over a dark base.
        if(ledge_px) begin
            if(ledge_ly<8) rgb=plat_px(ledge_lx,ledge_ly,ledge_w,1'b0);
            else rgb=plat_base_px(ledge_lx,ledge_ly-4'd8,ledge_w,1'b0);
        end

        // Third-level resize buttons: standard 21x7 bevel pedals; the
        // plus/minus plaques above remain exactly as before.
        if(pad_px && (!pad_pressed || pad_ly>=2))
            rgb=btn_px(pad_lx,pad_ly,pad_pressed);
        if(plate && u>=8 && u<24 && y>=413 && y<430) begin
            rgb=(u==8 || u==23 || y==413 || y==429) ? 24'h87508e : 24'h372836;
            if(u>=11 && u<=20 && y>=420 && y<=422) rgb=24'hffe5bb;
            if(plate_plus && u>=15 && u<=17 && y>=416 && y<=426) rgb=24'hffe5bb;
        end

        // High switch: same 21x7 bevel pedal in the purple/violet lift palette,
        // with its upward arrow painted into the cap.
        if(sw_px && (!upper_pressed || sw_ly>=2))
            rgb=switch_px(sw_lx,sw_ly,upper_pressed);
        if((x==486 || x==537) && y>=328 && y<456 && y[2:0]<4) rgb=24'h87508e;
        if(lift_px)
            rgb=plat_px(lift_lx,lift_ly,9'd64,1'b1);

        // Twin bevel-relief temple doors (orange for red player, cyan for blue).
        if(x>=544 && x<608 && y>=284 && y<328)
            rgb=door_px(door_lx[5:0],door_ly,door_blue);

        // Red gem on the upper ledge and blue gem on the floor; each remains
        // until its matching-color player collects it.
        if(!gem_r && grx<10 && gry<10 && grx+gry<=10) begin
            rgb=24'h131615;
            if(grx+gry<=8) rgb=y<312 ? 24'hff462a : 24'hbd2524;
            if(grx+gry<5 && x<=328) rgb=24'hff462a;
            if(grx<3 && gry==3 && y<312) rgb=24'hfffbd6;
            if(anim_frame && gry==0 && grx<=2) rgb=24'hffffff;
        end
        if(!gem_b && gbx<10 && gby<10 && gbx+gby<=10) begin
            rgb=24'h131615;
            if(gbx+gby<=8) rgb=y<432 ? 24'h39dcff : 24'h128bbd;
            if(gbx+gby<5 && x<=392) rgb=24'h39dcff;
            if(gbx<3 && gby==3 && y<432) rgb=24'hfffbd6;
            if(anim_frame && gby==0 && gbx<=2) rgb=24'hffffff;
        end

        // Upper-left timer and countdown bar (digits keep their 5x7 shape).
        if(x>=50 && x<410 && y>=24 && y<32)
            rgb=x>=bar_end ? 24'h454329 : seconds<=10 ? 24'hff4769 : 24'hffcf84;
        if(y>=1 && y<21 && x>=52 && x<=122 && tx<12 && bits[14-((y-1)>>2)*3-tx[3:2]])
            rgb=24'hffe77e;
        if(x>=86 && x<=89 && ((y>=5 && y<9)||(y>=13 && y<17)))
            rgb=24'hffe77e;
        // Gem counter beside the upper-left timer: two 9x8 slots matching the
        // level-two HUD language; a collected slot turns cream.
        if(y>=4 && y<12 && ((x>=132 && x<141) || (x>=146 && x<155))) begin
            if(x<141) rgb=gem_r ? 24'hfff3bc : 24'hff5434;
            else rgb=gem_b ? 24'hfff3bc : 24'h51d6ff;
        end
        if(state==3 && (y<5 || y>474 || x<5 || x>634)) rgb=24'hff4f25;
        if(oa && pa) rgb=ca;
        if(ob && pb) rgb=cb;
        if(bars) case(x/80)
            0:rgb=24'hffffff; 1:rgb=24'hffff00; 2:rgb=24'h00ffff; 3:rgb=24'h00ff00;
            4:rgb=24'hff00ff; 5:rgb=24'hff0000; 6:rgb=24'h0000ff; default:rgb=0;
        endcase
        if(x>=640 || y>=480) rgb=0;
    end
endmodule

`timescale 1ns/1ps
module render_level1_original(input [9:0] x,y,ax,bx,box_x, input [8:0] ay,by,box_y,
              input door,input [2:0] state,input [6:0] seconds,input bars,
              input [1:0] selected,input [1:0] motion_a,motion_b,input anim_frame,
              input face_a,face_b,
              output reg [23:0] rgb);
    wire [3:0] tile;
    map_rom scenery(2'd1,x[9:5],y[8:5],tile);
    wire [4:0] u=x[4:0], v=y[4:0];
    wire [4:0] brick=x[4:0]^{y[4],4'b0};
    wire [3:0] row=y[3:0];
    wire [9:0] dx=x-ax,dy=y-ay,ex=x-bx,ey=y-by;
    wire pa=dx<16 && dy<16, pb=ex<16 && ey<16;
    wire [9:0] qx=x-box_x,qy=y-box_y;
    wire box_visible=qx<24 && qy<24;
    wire box_ink=box_visible && (qx<3 || qx>20 || qy<3 || qy>20 ||
                    ((qx[2:0]==0 || qy[2:0]==0) && qx>3 && qx<20 && qy>3 && qy<20));
    wire [3:0] sprite_ax=dx[3:0],sprite_ay=dy[3:0];
    wire [3:0] sprite_bx=ex[3:0],sprite_by=ey[3:0];
    wire opaque_a,opaque_b;
    wire [23:0] color_a,color_b;
    temple_sprite sprite_a(sprite_ax,sprite_ay,1'b0,face_a,motion_a,anim_frame,color_a);
    temple_sprite sprite_b(sprite_bx,sprite_by,1'b1,face_b,motion_b,anim_frame,color_b);
    assign opaque_a=color_a!=0;
    assign opaque_b=color_b!=0;
    wire [6:0] arch=x[6:0]<64 ? 63-x[6:0] : x[6:0]-64;
    wire [6:0] arch_y=y[6:0];
    wire [3:0] tooth=u[3] ? ~u[2:0]:u[2:0];
    wire [9:0] bar_end=50+{seconds,2'b0};
    wire [6:0] minute=seconds>=60 ? seconds-60 : seconds;
    wire [3:0] tens=minute>=50 ? 5 : minute>=40 ? 4 : minute>=30 ? 3 :
                    minute>=20 ? 2 : minute>=10 ? 1 : 0;
    wire [3:0] digit=x<302 ? 0 : x<320 ? seconds>=60 : x<341 ? tens : minute-tens*10;
    wire [9:0] timer_x=x<302 ? x-284 : x<320 ? x-302 : x<341 ? x-326 : x-343;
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
    // Five columns per letter, one blank column between letters.
    function [34:0] glyph(input [7:0] ch);
        case(ch)
          "A": glyph=35'b01110_10001_10001_11111_10001_10001_10001;
          "C": glyph=35'b01110_10001_10000_10000_10000_10001_01110;
          "D": glyph=35'b11110_10001_10001_10001_10001_10001_11110;
          "E": glyph=35'b11111_10000_10000_11110_10000_10000_11111;
          "G": glyph=35'b01110_10001_10000_10111_10001_10001_01110;
          "I": glyph=35'b11111_00100_00100_00100_00100_00100_11111;
          "L": glyph=35'b10000_10000_10000_10000_10000_10000_11111;
          "M": glyph=35'b10001_11011_10101_10101_10001_10001_10001;
          "N": glyph=35'b10001_11001_11001_10101_10011_10011_10001;
          "O": glyph=35'b01110_10001_10001_10001_10001_10001_01110;
          "P": glyph=35'b11110_10001_10001_11110_10000_10000_10000;
          "R": glyph=35'b11110_10001_10001_11110_10100_10010_10001;
          "S": glyph=35'b01111_10000_10000_01110_00001_00001_11110;
          "T": glyph=35'b11111_00100_00100_00100_00100_00100_00100;
          "U": glyph=35'b10001_10001_10001_10001_10001_10001_01110;
          "V": glyph=35'b10001_10001_10001_10001_10001_01010_00100;
          "W": glyph=35'b10001_10001_10001_10101_10101_10101_01010;
          "Y": glyph=35'b10001_10001_01010_00100_00100_00100_00100;
          "1": glyph=35'b00100_01100_00100_00100_00100_00100_01110;
          "2": glyph=35'b01110_10001_00001_00010_00100_01000_11111;
          "3": glyph=35'b11110_00001_00001_01110_00001_00001_11110;
          default:glyph=0;
        endcase
    endfunction
    // 32 px character cells with a 20 x 28 px glyph, centered per line.
    wire menu=state==0, soon=state==6;
    wire [1:0] menu_row=y<224 ? 0 : y<272 ? 1 : 2;
    wire menu_selected=selected==menu_row;
    wire menu_area=menu && y>=176 && y<320 && x>=176 && x<464;
    wire prompt=menu && y>=352;
    wire [87:0] label_text=menu_area ?
                             (menu_row==0 ? "LEVEL 1    " :
                              menu_row==1 ? "LEVEL 2    " : "LEVEL 3    ") :
                           prompt ? "PRESS ENTER" :
                           menu ? "SELECT     " : soon ? "COMING SOON" :
                           state==1 ? "READY      " : state==4 ? "WIN        " :
                           state==5 ? "LOST       " : "           ";
    wire [9:0] tx=x-(menu_area ? 214 : prompt || soon ? 150 : menu ? 230 :
                     state==1 ? 246 : state==4 ? 278 : 262);
    wire [9:0] ty=y-(menu_area ? (menu_row==0 ? 186 : menu_row==1 ? 234 : 282) :
                     prompt ? 352 : soon ? 226 : menu ? 106 : 64);
    wire [34:0] bitmap=glyph(label_text[87-tx[8:5]*8 -: 8]);
    wire ink=tx<352 && tx[4:0]<20 && ty<28 && bitmap[34-ty[4:2]*5-tx[4:2]];

    always @* begin
        // Share level two's recessed masonry, arch rhythm and muted temple palette.
        rgb=y<96 ? 24'h36381d : y<288 ? 24'h2c3019 : 24'h272a17;
        if(x[6]^y[5]) rgb=rgb+24'h030301;
        if(brick==0 || row==0) rgb=rgb-24'h090905;
        else if(row==1) rgb=rgb+24'h030302;
        if(arch<38 && arch_y>23 && arch_y+14>arch && arch_y<114)
            rgb=arch>32 || arch_y<30 || arch_y+6<arch ? 24'h3d4024 : 24'h222513;
        if((x[6:0]==33 && y[5:0]==43) || (x[7:0]==88 && y[6:0]==54))
            rgb=anim_frame ? 24'hfff195 : 24'h988850;
        if(!menu && !soon) begin
        case(tile)
          1: begin
              rgb=v<3 ? 24'hf8d482 : v<7 ? 24'hcaa463 : 24'h967c50;
              if(brick==0 || row==0) rgb=24'h312a1e;
              if(v>=7 && (brick==0 || row[2:0]==0)) rgb=24'h503b29;
          end
          2: if(v<12) begin
              rgb=v<3 ? 24'hf8d482 : v<7 ? 24'hcaa463 : 24'h967c50;
              if(v>=7 && (brick==0 || row[2:0]==0)) rgb=24'h503b29;
              if(v<7 && (brick==0 || row[2:0]==0)) rgb=24'h58462d;
          end
          3: if(v+{tooth,2'b0}>=28) rgb=v<12 ? 24'hf8d482:24'hff4769;
          5: if(!door) rgb=u<3 || u>28 ? 24'h312a1e :
                         (brick[2]^row[2]) ? 24'ha34b58:24'hcf6a58;
          6: begin
              rgb=door ? 24'h26301c:24'h242019;
              if (u<2 || u>29 || v<2 || v>29) rgb=door ? 24'h69e8ff:24'hff6638;
              if (u>=10 && u<=21 && (v==u || v+u==31 || v==u+1 || v+u==32)) rgb=24'hffe5bb;
          end
          7: begin
              if(v>=26) rgb=24'h372836;
              if(v>=(door ? 29 : 24) && u>=1 && u<31)
                  rgb=door ? 24'h69e8ff : 24'hff9424;
          end
          default: ;
        endcase
        if(x>=480 && x<484 && y>=439 && y<448) rgb=24'h8893b8;
        if(box_visible) rgb=(qx==qy || qx+qy==23) ? 24'hffe09b : 24'h75402e;
        if(box_ink) rgb=((qx[2:0]==0 || qy[2:0]==0) ? 24'h9c673c : 24'hc98a4b);
        if(opaque_a && pa) rgb=color_a;
        if(opaque_b && pb) rgb=color_b;
        if(y>=22 && y<30 && x>=50 && x<410)
            rgb=x>=bar_end ? 24'h454329 : seconds<=10 ? 24'hff4769:24'hffcf84;
        if(y>=4 && y<24 && timer_x<12 && bits[14-(y-4)/4*3-timer_x[3:2]])
            rgb=24'hffe77e;
        if(x>=318 && x<=321 && ((y>=8 && y<12)||(y>=16 && y<20))) rgb=24'hffe77e;
        if(y>=20 && y<32 && x>=442 && x<454) rgb=door ? 24'h69e8ff:24'hff9424;
        if(state==3 && (y<5 || y>474 || x<5 || x>634)) rgb=24'hff4769;
        end else begin
            if(x>=128 && x<512 && y>=80 && y<408) rgb=24'h192046;
            if(x>=144 && x<496 && (y==94 || y==393)) rgb=24'h596080;
            if(menu_area && y>=180 && y<316 && y!=224 && y!=225 && y!=272 && y!=273) begin
                rgb=menu_selected ? 24'h79efd1 : 24'h30365a;
                if(x<182 || x>=458) rgb=menu_selected ? 24'hfff0c9 : 24'h596080;
            end
        end
        if(ink) rgb=menu_area && menu_selected ? 24'h192046 :
                    state==5 ? 24'hff7182 : state==4 ? 24'h7dffb1 :
                    prompt ? 24'h79efd1 : 24'hfff0c9;
        if(bars) case(x/80)
            0:rgb=24'hffffff; 1:rgb=24'hffff00; 2:rgb=24'h00ffff; 3:rgb=24'h00ff00;
            4:rgb=24'hff00ff; 5:rgb=24'hff0000; 6:rgb=24'h0000ff; default:rgb=0;
        endcase
        if (x>=640 || y>=480) rgb=0;
    end
endmodule

