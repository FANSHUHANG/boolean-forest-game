`timescale 1ns/1ps
module tb_visual;
    reg [9:0] x=0,y=0;
    reg [9:0] ax=128,bx=192;
    reg [8:0] ay=240,by=240;
    reg [5:0] size_a=0,size_b=0;
    reg [1:0] ma=0,mb=0;
    reg face_a=1,face_b=1,anim=0;
    wire [23:0] c1,c3,c3c;
    render r1(x,y,ax,bx,10'd352,ay,by,9'd424,1'b0,3'd2,7'd90,1'b0,
        2'd0,ma,mb,anim,face_a,face_b,2'd1,6'd0,6'd0,9'd448,1'b0,1'b0,c1);
    render r3(x,y,ax,bx,10'd352,ay,by,9'd424,1'b0,3'd2,7'd90,1'b0,
        2'd2,ma,mb,anim,face_a,face_b,2'd3,size_a,size_b,9'd448,1'b0,1'b0,c3);
    render r3c(x,y,ax,bx,10'd352,ay,by,9'd424,1'b0,3'd2,7'd90,1'b0,
        2'd2,ma,mb,anim,face_a,face_b,2'd3,size_a,size_b,9'd448,1'b1,1'b1,c3c);
    reg [3:0] sx=0,sy=0;
    reg team=0;
    wire op;
    wire [23:0] expected;
    temple_sprite sprite(sx,sy,team,face_a,ma,anim,expected);
    assign op=expected!=0;
    integer xx,yy,m,f,a,t,scale,ix,iy;
    integer diff_walk=0,diff_jump=0,diff_face=0;
    reg [24:0] idle [0:255];
    initial begin
        // Levels 1 and 3 share the temple masonry palette and texture.
        ax=48; bx=80; ay=432; by=432;
        x=105; y=40; #1;
        if(c1!==24'h36381d) $fatal(1,"level 1 temple background mismatch");
        if(c3!==24'h36381d) $fatal(1,"temple background palette mismatch");
        if(c1!==c3) $fatal(1,"level 1 background differs from shared temple masonry");
        // Preserve the original first-level platform location and give it the
        // same sandstone cap used by the temple levels.
        x=110; y=385; #1;
        if(c1!==24'hf8d482) $fatal(1,"level 1 platform cap mismatch");
        // First-level players use the existing temple sprite at the same pixel.
        ax=128; bx=192; ay=240; by=240; sx=4; sy=9; team=0; #1;
        x=132; y=249; #1;
        if(c1!==expected) $fatal(1,"level 1 temple character mismatch got=%h expected=%h",c1,expected);
        ax=128; bx=192; ay=240; by=240;
        // Every intermediate square uses floor(local*16/width) on both axes.
        for(t=0;t<2;t=t+1) for(m=0;m<4;m=m+1)
        for(f=0;f<2;f=f+1) for(a=0;a<2;a=a+1)
        for(scale=0;scale<=32;scale=scale+2) begin
            team=t; ma=m; mb=m; face_a=f; face_b=f; anim=a;
            size_a=scale; size_b=scale;
            for(yy=0;yy<16+scale;yy=yy+1) for(xx=0;xx<16+scale;xx=xx+1) begin
                sx=xx*16/(16+scale); sy=yy*16/(16+scale);
                x=(t ? 192 : 128)+xx; y=240+yy; #1;
                if(t ? (r3.level3_scene.sbx!==sx || r3.level3_scene.sby!==sy || r3.level3_scene.ob!==op) :
                       (r3.level3_scene.sax!==sx || r3.level3_scene.say!==sy || r3.level3_scene.oa!==op))
                    $fatal(1,"intermediate coordinate or transparency mismatch");
                if(op && c3!==expected) $fatal(1,"sprite scale/mirror/motion mismatch at width %0d",16+scale);
            end
        end
        // The original third-level controls remain visible in the temple palette.
        size_a=0; size_b=0; ax=48; bx=80; ay=432; by=432; x=176; y=421; #1;
        if(c3!==24'hffe5bb) $fatal(1,"minus button symbol mismatch");
        x=240; y=418; #1;
        if(c3!==24'hffe5bb) $fatal(1,"plus button symbol mismatch");
        x=300; y=328; #1;
        if(c3!==24'hfff7d6) $fatal(1,"raised level three platform top highlight mismatch got=%h",c3);
        // Marked gem positions: red on the upper ledge, blue on the floor.
        x=328; y=307; #1;
        if(c3!==24'hff462a) $fatal(1,"red gem missing on upper ledge got=%h",c3);
        x=392; y=427; #1;
        if(c3!==24'h39dcff) $fatal(1,"blue gem missing on floor got=%h",c3);
        // Twin exits use the beveled tan frame with flame / droplet emblems.
        x=544; y=284; #1;
        if(c3!==24'h171b11) $fatal(1,"door outline missing got=%h",c3);
        x=550; y=285; #1;
        if(c3!==24'hffe6a0) $fatal(1,"door frame top highlight missing got=%h",c3);
        x=550; y=286; #1;
        if(c3!==24'he8c987) $fatal(1,"door frame top face missing got=%h",c3);
        x=574; y=300; #1;
        if(c3!==24'ha88147) $fatal(1,"door frame right dark bevel missing got=%h",c3);
        x=560; y=290; #1;
        if(c3!==24'h2a2118) $fatal(1,"door recessed field missing got=%h",c3);
        x=547; y=292; #1;
        if(c3!==24'hffa25a) $fatal(1,"red inner rim highlight missing got=%h",c3);
        x=560; y=293; #1;
        if(c3!==24'hff6638) $fatal(1,"red flame tip missing got=%h",c3);
        x=554; y=304; #1;
        if(c3!==24'hff6638) $fatal(1,"red flame side lick missing got=%h",c3);
        x=560; y=310; #1;
        if(c3!==24'hffea68) $fatal(1,"red flame core missing got=%h",c3);
        x=560; y=315; #1;
        if(c3!==24'hff6638) $fatal(1,"red door bar missing got=%h",c3);
        x=579; y=292; #1;
        if(c3!==24'hc8fbff) $fatal(1,"blue inner rim highlight missing got=%h",c3);
        x=592; y=293; #1;
        if(c3!==24'h69e8ff) $fatal(1,"blue droplet tip missing got=%h",c3);
        x=595; y=304; #1;
        if(c3!==24'h69e8ff) $fatal(1,"blue droplet body missing got=%h",c3);
        x=592; y=310; #1;
        if(c3!==24'hdeffff) $fatal(1,"blue droplet core missing got=%h",c3);
        x=592; y=316; #1;
        if(c3!==24'h69e8ff) $fatal(1,"blue door bar missing got=%h",c3);
        // The landing uses the same bevel-relief slab over a dark foundation.
        x=550; y=329; #1;
        if(c3!==24'hffe6a0) $fatal(1,"landing end-cap highlight missing got=%h",c3);
        x=550; y=335; #1;
        if(c3!==24'h3a2818) $fatal(1,"landing outline layer missing got=%h",c3);
        x=550; y=342; #1;
        if(c3!==24'h1d130c) $fatal(1,"landing shadow layer missing got=%h",c3);
        x=486; y=328; #1;
        if(c3!==24'h87508e) $fatal(1,"lift rail mismatch");
        x=500; y=448; #1;
        if(c3!==24'hf8e5ff) $fatal(1,"lift platform mismatch got=%h",c3);
        // Level 1 keeps the centered countdown; level 3 uses the upper-left one.
        x=306; y=4; #1;
        if(c1!==24'hffe77e) $fatal(1,"level 1 countdown digit mismatch");
        x=319; y=9; #1;
        if(c1!==24'hffe77e) $fatal(1,"level 1 countdown separator mismatch");
        x=52; y=1; #1;
        if(c3!==24'hffe77e) $fatal(1,"level 3 upper-left countdown digit mismatch got=%h",c3);
        x=86; y=5; #1;
        if(c3!==24'hffe77e) $fatal(1,"level 3 upper-left countdown separator mismatch got=%h",c3);
        // Gem counter beside the timer: two slots; collected slots turn cream.
        x=132; y=4; #1;
        if(c3!==24'hff5434) $fatal(1,"red gem counter slot mismatch got=%h",c3);
        if(c3c!==24'hfff3bc) $fatal(1,"collected red gem counter slot mismatch got=%h",c3c);
        x=146; y=4; #1;
        if(c3!==24'h51d6ff) $fatal(1,"blue gem counter slot mismatch got=%h",c3);
        if(c3c!==24'hfff3bc) $fatal(1,"collected blue gem counter slot mismatch got=%h",c3c);
        // Ensure direction and movement really produce distinct artwork.
        ma=0; face_a=1; anim=0; team=0;
        for(yy=0;yy<16;yy=yy+1) for(xx=0;xx<16;xx=xx+1) begin
            sx=xx; sy=yy; #1; idle[yy*16+xx]={op,expected};
        end
        for(yy=0;yy<16;yy=yy+1) for(xx=0;xx<16;xx=xx+1) begin
            sx=xx; sy=yy; ma=1; face_a=1; anim=1; #1;
            if({op,expected}!==idle[yy*16+xx]) diff_walk=diff_walk+1;
            ma=2; #1; if({op,expected}!==idle[yy*16+xx]) diff_jump=diff_jump+1;
            ma=0; face_a=0; #1; if({op,expected}!==idle[yy*16+xx]) diff_face=diff_face+1;
        end
        if(diff_walk==0 || diff_jump==0 || diff_face==0) $fatal(1,"missing distinct animation/direction");
        $display("VISUAL_REGRESSION_PASS"); $finish;
    end
endmodule
