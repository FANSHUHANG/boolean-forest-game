`timescale 1ns/1ps
// Level one route uses only PS/2 make/break frames and board buttons.
module tb_level1;
    reg clk=0, reset=1, tick=0, restart=0, psclk=1, dat=1;
    reg [9:0] px=0, py=0;
    wire valid, err;
    wire [7:0] code;
    wire [9:0] keys;
    wire [7:0] seconds;
    wire level2_mode;
    wire [23:0] rgb;
    always #20 clk=!clk;
    ps2_rx rx(clk, reset||restart, psclk, dat, code, valid, err);
    key_map km(clk, reset||restart, valid, err, code, keys);
    game_scene d(clk, reset, tick, keys, restart, 1'b0, 1'b0, px, py, seconds, level2_mode, rgb);
    wire [9:0] ax=d.l1.ax, bx=d.l1.bx;
    wire [8:0] ay=d.l1.ay, by=d.l1.by;
    wire [2:0] st=d.l1_state;
    integer frames=0;
    reg routing=0;
    task check(input logic ok, input string msg);
        if(ok!==1'b1) $fatal(1,"%s frame=%0d A=%0d,%0d B=%0d,%0d box=%0d,%0d tilt=%0d,%0d state=%0d vy=%0d dy=%0d boost=%0d",
            msg,frames,ax,ay,bx,by,d.l1.box_x,d.l1.box_y,d.l1.tilt_mag,d.l1.tilt_neg,st,
            d.l1.vy[0],d.l1.dy,d.l1.boost);
    endtask
    task send(input [7:0] c);
        reg [10:0] bits;
        integer n;
        begin
            bits={1'b1,~^c,c,1'b0};
            for(n=0;n<11;n=n+1) begin
                dat=bits[n]; repeat(12) @(negedge clk); psclk=0;
                repeat(12) @(negedge clk); psclk=1;
            end
            repeat(14) @(negedge clk);
        end
    endtask
    task setkeys(input [9:0] k);
        integer n; reg [7:0] c;
        begin
            for(n=0;n<10;n=n+1) if(keys[n]!=k[n]) begin
                case(n)
                0:c='h1c;1:c='h23;2:c='h1d;3:c='h6b;4:c='h74;5:c='h75;
                6:c='h16;7:c='h1e;8:c='h26;default:c='h5a;
                endcase
                if(n>=3 && n<=5) send('he0);
                if(!k[n]) send('hf0);
                send(c);
            end
            check(keys==k,"serial keyboard");
        end
    endtask
    task press(input [9:0] k); begin setkeys(k); setkeys(0); end endtask
    task btn; begin restart=1; repeat(4) @(negedge clk); restart=0; repeat(4) @(negedge clk); end endtask
    task runf(input [9:0] k, input integer count);
        integer j;
        begin
            setkeys(k);
            for(j=0;j<count;j=j+1) begin
                tick=1; @(negedge clk); tick=0; repeat(32) @(negedge clk); frames=frames+1;
                check(d.l1.phase==0,"frame complete");
                if(routing) begin
                    check(st==2 || st==4,"route death/timeout");
                    check(!d.l1.rock(ax,ay,16,16) && !d.l1.rock(bx,by,16,16),"terrain penetration");
                    check(!d.l1.rect(ax,ay,16,16,bx,by,bx+16,by+16),"overlap");
                end
            end
        end
    endtask
    task capture(input string name);
        integer fd,xx,yy,ppx,ppy;
        begin
            if($test$plusargs("preview")) begin
                fd=$fopen(name,"w");
                for(yy=0;yy<480;yy=yy+1) begin
                    for(xx=0;xx<640;xx=xx+1) begin
                        // Present the predecessor raster position so the
                        // block-RAM alcove prefetch lands on (xx,yy).
                        if(xx==0) begin
                            ppx=799; ppy=(yy==0) ? 524 : yy-1;
                        end else begin
                            ppx=xx-1; ppy=yy;
                        end
                        px=ppx; py=ppy; @(posedge clk); #1;
                        px=xx; py=yy; #1;
                        if(^rgb===1'bx) $fatal(1,"unknown pixel");
                        $fwrite(fd,"%06h",rgb);
                    end
                    $fdisplay(fd,"");
                end
                $fclose(fd); @(negedge clk);
            end
        end
    endtask
    task walk(input bit blue, input integer target);
        integer diff;
        begin
            diff=target-(blue ? bx : ax);
            if(diff>0) runf(blue ? 16 : 2,(diff+1)/2);
            else runf(blue ? 8 : 1,(1-diff)/2);
            diff=target-(blue ? bx : ax);
            check(diff>=-2 && diff<=2,$sformatf("walk to %0d",target));
        end
    endtask
    task place_pair(input integer x0,y0,x1,y1);
        integer j;
        begin
            d.l1.x[0]=x0; d.l1.x[1]=x1; d.l1.y[0]=y0; d.l1.y[1]=y1;
            for(j=0;j<2;j=j+1) begin
                d.l1.vy[j]=0; d.l1.frac[j]=0; d.l1.grace[j]=0; d.l1.buffer_count[j]=0;
            end
            d.l1.grounded=3;
        end
    endtask
    reg [23:0] pv;
    task peek(input [9:0] xx,yy);
        begin px=xx; py=yy; #1; pv=rgb; end
    endtask
    integer elapsed_before;
    reg [255:0] frozen;
    function [255:0] sample;
        sample={ax,ay,bx,by,d.l1.box_x,d.l1.box_y,d.l1.elev_y,d.l1.elev_up,
                d.l1.gems,d.l1.anim,d.l1.vy[0],d.l1.vy[1],seconds};
    endfunction
    initial begin
        repeat(5) @(negedge clk); reset=0;
        press(512); check(d.active && d.one && st==1,"select level one");
        // The start gate is gone: nothing is drawn or blocked on the start
        // ledge, only the middle pillar gate remains.
        check(d.l1.gate_green_closed,"pillar gate closed at start");
        peek(10'd126,10'd62); check(pv!=24'hf4cf3a && pv!=24'hdcdcd2,"no start gate drawn");
        peek(10'd300,10'd200); check(pv==24'h57c834,"pillar gate drawn closed");
        peek(10'd447,10'd336); check(pv==24'he8d29b,"pool left railing drawn");
        peek(10'd446,10'd345); check(pv==24'ha98f5c,"pool railing post");
        // Beveled-emboss mechanism skin (level one wood/gold/green/purple slots).
        peek(10'd161,10'd215); check(pv==24'h07140d,"weight plate contour");
        peek(10'd163,10'd215); check(pv==24'hd6ffd8,"weight plate top highlight");
        peek(10'd168,10'd217); check(pv==24'hf3fff3,"weight plate chevron");
        peek(10'd325,10'd83); check(pv==24'hd6ffd8,"green plate top highlight");
        peek(10'd330,10'd85); check(pv==24'hf3fff3,"green plate chevron");
        peek(10'd492,10'd224); check(pv==24'hf8e5ff,"lift corner cap");
        peek(10'd492,10'd231); check(pv==24'h191322,"lift dark bottom edge");
        peek(10'd300,10'd432); check(pv==24'hffe9b0,"plank top highlight");
        peek(10'd300,10'd436); check(pv==24'h6b5233,"plank dark edge");
        peek(10'd481,10'd429); check(pv==24'h18081f,"lever outline");
        peek(10'd481,10'd431); check(pv==24'hfff0ff,"lever grip highlight");
        capture("level1.hex");
        routing=1;
        // Both hop off the start ledge onto the middle floor.
        runf(2,1); check(st==2,"play");
        walk(0,150); runf(0,45);
        check(ay==208 && ax==150,"red lands");
        walk(0,270); check(ay==208 && ax==270,"red parks before the gate");
        walk(1,152); runf(0,45);
        check(by==208 && bx==152,"blue lands");
        check(d.l1.gate_green_closed,"pillar gate still closed behind both");
        check(!d.l1.yellow_pad,"a single body weighs one");
        // Blue crosses the crate to reach its left side.
        walk(1,84); check(by==208 && bx==84,"blue at crate side");
        runf(40,1); runf(8,44); runf(0,8);
        check(by==208 && bx==16,"blue jumps over crate");
        // Push the crate onto the yellow plate.
        walk(1,42); check(bx==42,"blue behind crate");
        runf(16,56);
        check(by==208 && bx==154 && d.l1.box_x==170 && d.l1.box_y==176,"crate on plate");
        check(d.l1.yellow_pad && !d.l1.gate_green_closed,"plate opens pillar gate");
        peek(10'd300,10'd200); check(pv!=24'h57c834,"pillar gate drawn open");
        capture("level1_plate.hex");
        // Red passes the opened pillar gate.
        walk(0,404); check(ay==208 && ax==404,"red at hatch");
        // Red jumps onto the solid slab from its left, walks to the open strip
        // right of the ramp tail, jumps and steers left onto the ramp, then
        // climbs up to the green plate.
        walk(0,370);
        runf(4,12); runf(6,12); runf(0,14);
        check(ay==152 && ax==394,"red on slab");
        runf(2,5); check(ay==152 && ax==404,"red beside the ramp tail");
        runf(4,10); runf(5,3); runf(0,20);
        check(ay==105 && ax==398 && d.l1.grounded[0],"red lands on the ramp");
        runf(1,40);
        check(ay==76 && ax==318 && d.l1.green_pad,"red on green plate");
        // Blue pushes the crate right through the held gate into the hatch.
        runf(16,120);
        check(by==208 && bx==394 && d.l1.box_x==410 && d.l1.box_y==176,"crate at hatch lip");
        check(!d.l1.yellow_pad && d.l1.green_pad && !d.l1.gate_green_closed,"green plate holds gate");
        runf(16,6);
        check(d.l1.box_x>=418 && d.l1.box_y>177,"crate falls into hatch");
        runf(0,70);
        check(d.l1.box_x==407 && d.l1.box_y==408,"crate slid down the chute");
        runf(8,40);
        check(bx==326,"blue backs off the hatch");
        // Red descends the ramp, drops through the hatch and lands on the crate.
        walk(0,404);
        runf(2,2); runf(0,50);
        check(ax==408 && ay==152,"red rests on slab");
        runf(2,2); runf(0,70);
        check(ax==412 && ay==386,"red on the basin bank");
        runf(1,2); runf(0,70);
        check(ax==408 && ay==392,"red stands on the crate");
        // Red climbs off the crate, pushes it onto the seesaw right end.
        walk(0,432); runf(0,70);
        check(ax==432 && ay==440,"red right of crate");
        runf(1,42);
        check(ax==348 && ay==440 && d.l1.box_on_board && d.l1.box_right,"crate on seesaw");
        check(d.l1.tilt_mag==53 && d.l1.tilt_neg==0,"crate rests on right end");
        // Red jumps over the crate onto the plank and walks to the raised tip.
        runf(5,50); runf(0,10);
        check(ax==266 && ay==399, "red on plank");
        walk(0,168);
        check(ax==168 && ay==334,"red at plank tip");
        check(d.l1.tilt_mag==53 && d.l1.tilt_neg==0,"crate counterweights the plank");
        // Red leaps the pillar to the exit ledge and walks to his door.
        runf(5,48); runf(0,6);
        check(ax==72 && ay==357,"red on exit ledge");
        walk(0,34);
        check(ax==34 && ay==357 && d.l1.red_ok && !d.l1.blue_ok,"red at door");
        // Blue drops through the hatch, follows over the plank and reaches the blue door.
        walk(1,404);
        runf(16,4); runf(0,70);
        check(bx==412 && by==386,"blue on the basin bank");
        runf(8,2); runf(0,70);
        check(bx==408 && by==440,"blue on bottom floor");
        walk(1,364); check(bx==364 && by==440,"blue at plank foot");
        runf(40,50); runf(0,10);
        check(bx==266 && by==399,"blue on plank");
        walk(1,168);
        check(bx==168 && by==334,"blue at plank tip");
        runf(40,48); runf(0,6);
        check(bx==78 && by==357 && d.l1.blue_ok && d.l1.red_ok && st==4,"both doors win");
        routing=0;
        capture("level1_win.hex");
        peek(10'd40,10'd340); check(pv!=24'hff6638,"open door drawn empty");
        $display("FOREST_ROUTE_PASS frames=%0d remaining=%0d gems=%0d",frames,seconds,d.l1.gems);
        setkeys(0); btn; check(!d.active && d.state==0,"win to menu");
        // Deposits below isolate faults and rare edge cases. No route deposits.
        press(512); check(d.active && d.one && st==1,"level one again");
        runf(2,1); check(st==2,"play");
        // The start ledge is open: red walks straight past the old gate post.
        place_pair(80,96,300,208); runf(0,1);
        check(!d.l1.rock(120,60,16,16),"start ledge has no gate body");
        runf(2,30); check(ax==140 && ay==96,"red walks freely along the start ledge");
        place_pair(250,208,300,208); runf(0,1);
        // Plate weight: two bodies weigh two, the crate weighs three.
        place_pair(164,208,176,208); runf(0,1);
        check(!d.l1.yellow_pad && d.l1.gate_green_closed,"two bodies");
        d.l1.box_x=165; d.l1.box_y=176; runf(0,1);
        check(d.l1.yellow_pad && !d.l1.gate_green_closed,"crate plus bodies");
        place_pair(40,208,250,208); runf(0,1);
        check(d.l1.yellow_pad && !d.l1.gate_green_closed,"crate alone holds");
        peek(10'd163,10'd217); check(pv==24'h63d16b,"pressed weight plate drops its highlight");
        d.l1.box_x=58; d.l1.box_y=176;
        place_pair(200,208,326,76); runf(0,1);
        check(!d.l1.yellow_pad && d.l1.green_pad && !d.l1.gate_green_closed,"green plate holds");
        // Crate stays reachable at the left wall and can be pushed back.
        place_pair(300,208,200,208); d.l1.box_x=32; d.l1.box_y=176; runf(0,1);
        check(d.l1.box_x==32 && d.l1.box_y==176,"crate at wall");
        d.l1.x[0]=16; d.l1.y[0]=208; d.l1.vy[0]=0; d.l1.frac[0]=0; d.l1.grounded=3;
        runf(1,4); check(d.l1.box_x==32 && d.l1.box_y==176,"no push into wall");
        runf(2,10); check(d.l1.box_x>=50 && d.l1.box_x<=54 && d.l1.box_y==176,"recover crate from wall");
        // Crate loses only by leaving the frame or touching liquid.
        place_pair(200,208,300,208); d.l1.box_x=412; d.l1.box_y=176; runf(0,90);
        check(d.l1.box_x==407 && d.l1.box_y==408,"crate free fall and chute slide");
        place_pair(200,208,300,208); d.l1.box_x=550; d.l1.box_y=176; runf(0,2);
        check(d.l1.box_x==58 && d.l1.box_y==176,"crate lost in lava returns home");
        // Crate as a stepping stone: jump on top (48 px) and stand there.
        place_pair(42,208,250,208); d.l1.box_x=58; d.l1.box_y=176; runf(0,2);
        check(d.l1.box_x==58 && d.l1.box_y==176,"crate at home");
        runf(4,12); runf(2,10); runf(0,12);
        check(ay==160 && ax>=58 && ax<=70,"red stands on crate top");
        // Solid surfaces: the slab blocks jumps from the middle floor, the
        // ramp blocks heads from the slab, and only the open strip right of
        // the ramp tail leads up. The basin bank and the seesaw plank are
        // solid underneath too.
        place_pair(398,208,250,208); runf(0,2);
        check(ax==398 && ay==208,"red under slab");
        runf(4,26);
        check(ax==398 && ay==208 && d.l1.grounded[0],"slab underside blocks jump from below");
        place_pair(394,152,250,208); runf(0,2);
        runf(4,20);
        check(ax==394 && ay==152 && d.l1.grounded[0],"ramp underside blocks jump from slab");
        place_pair(370,208,250,208); runf(0,2);
        runf(4,12); runf(6,12); runf(0,14);
        check(ax==394 && ay==152 && d.l1.grounded[0],"side jump onto solid slab");
        runf(2,5); check(ax==404 && ay==152,"slab strip right of ramp tail");
        runf(4,10); runf(5,3); runf(0,20);
        check(ax==398 && ay==105 && d.l1.grounded[0],"jump beside ramp tail and steer onto ramp");
        runf(1,38);
        check(ax==322 && ay==76 && d.l1.green_pad,"walk up the ramp to the green plate");
        place_pair(432,440,250,208); runf(0,2);
        runf(4,26); runf(0,40);
        check(ax==432 && ay==440 && d.l1.grounded[0],"bank underside blocks jump from below");
        place_pair(288,440,250,208); runf(0,2);
        runf(4,26); runf(0,40);
        check(ax==288 && ay==440 && d.l1.grounded[0],"seesaw plank underside blocks jump from below");
        // The basin slab now runs from the bank ramp to the shaft column.
        check(d.l1.rock(522,360,1,1) && d.l1.rock(520,370,1,1) && !d.l1.rock(522,340,1,1),"basin slab joins the column");
        // Seesaw: a single body tilts it left and dumps onto the floor below the doors.
        place_pair(200,208,168,334); runf(0,60);
        check(d.l1.tilt_neg==1 && d.l1.tilt_mag==53,"light side cannot hold");
        check(by==440,"red dumped to the bottom floor");
        check(!d.l1.red_ok && !d.l1.blue_ok,"not at doors");
        walk(1,100);
        check(by==440 && !d.l1.blue_ok,"floor below the doors");
        place_pair(250,208,300,208); runf(0,80);
        check(d.l1.tilt_neg==0 && d.l1.tilt_mag==53,"empty plank rests right-down");
        // Seesaw: crate (3) beats two bodies (2) on the other end.
        // Crate rides the plank and tilts it when alone on the left.
        place_pair(250,208,168,334); d.l1.box_x=324; d.l1.box_y=408;
        runf(0,40);
        check(d.l1.tilt_neg==0 && d.l1.tilt_mag==53,"crate outweighs a body");
        place_pair(168,334,184,344); d.l1.box_x=324; d.l1.box_y=408; runf(0,40);
        check(d.l1.tilt_neg==0 && d.l1.tilt_mag==53 && d.l1.a_left && d.l1.b_left,"crate outweighs both bodies");
        place_pair(250,208,300,208); d.l1.box_x=200; d.l1.box_y=326; runf(0,60);
        check(d.l1.box_on_board && d.l1.box_left && d.l1.tilt_neg==1 && d.l1.tilt_mag==53,"crate rides plank");
        check(d.l1.box_x==200 && d.l1.box_y==384,"crate carried by plank");
        d.l1.box_x=58; d.l1.box_y=176; place_pair(250,208,300,208); runf(0,80);
        check(d.l1.tilt_neg==0 && d.l1.tilt_mag==53,"plank returns after crate leaves");
        // Rigid plank: one fixed 192 px length, horizontal span shrinks with tilt.
        check(d.l1.seesaw_y(176,7'd53,1'b0)==350 && d.l1.seesaw_y(336,7'd53,1'b0)==456 &&
              d.l1.seesaw_y(175,7'd53,1'b0)==0 && d.l1.seesaw_y(337,7'd53,1'b0)==0,"plank tips at full tilt");
        check(d.l1.seesaw_y(176,7'd53,1'b1)==456 && d.l1.seesaw_y(336,7'd53,1'b1)==350,"plank flips");
        check(d.l1.seesaw_y(160,7'd0,1'b0)==403 && d.l1.seesaw_y(352,7'd0,1'b0)==403,"plank flat span");
        // Nobody can walk or be swept into the low wedge under the plank.
        place_pair(280,440,300,208); runf(0,2);
        runf(2,20);
        check(ax==292 && ay==440,"plank wedge stops a body walking under it");
        place_pair(320,440,300,208); runf(0,2);
        d.l1.tilt_mag=7'd53; d.l1.tilt_neg=1'b1; runf(0,60);
        check(d.l1.tilt_mag==7'd36 && d.l1.tilt_neg==1'b0,"body under the plank props it up");
        check(ay==440 && d.l1.seesaw_y(ax+8,d.l1.tilt_mag,d.l1.tilt_neg)<=10'd432,"body stays outside the plank");
        // Liquid affinity and respawn.
        place_pair(470,340,300,208); runf(0,1);
        check(st==3 && ax==80 && ay==96,"red in water");
        runf(0,29); check(st==3,"death delay");
        runf(0,1); check(st==2,"respawn");
        place_pair(300,208,470,340); runf(0,2);
        check(st==2 && by==340,"blue in water");
        place_pair(300,208,550,208); runf(0,1);
        check(st==3 && bx==38 && by==96,"blue in fire");
        runf(0,30); place_pair(550,208,300,208); runf(0,2);
        check(st==2 && ay==208,"red in fire");
        place_pair(540,440,300,208); runf(0,2);
        check(st==2 && ay==440,"red in floor lava");
        place_pair(300,208,540,440); runf(0,1);
        check(st==3 && bx==38,"blue in floor lava");
        runf(0,30);
        // Gem affinity. (Bit 2 was picked up at the plank tip above.)
        place_pair(250,208,300,208); runf(0,34);
        place_pair(323,53,300,300); runf(0,1);
        check(d.l1.gems==5,$sformatf("red gem gems=%0d",d.l1.gems));
        place_pair(250,208,323,53); runf(0,1);
        check(d.l1.gems==5,"blue ignores red gem");
        place_pair(323,53,250,208); runf(0,1);
        place_pair(250,208,589,53); runf(0,1);
        check(d.l1.gems==21,"blue gem");
        // Hidden boost gem: only red gem 3 (beside the basin column) arms
        // three charged fire jumps; the gem art itself does not change, and a
        // normal jump cannot climb the middle step (top y=372).
        place_pair(536,356,300,208); runf(0,2);
        check(!d.l1.gems[3] && d.l1.boost==0,"no boost before the hidden gem");
        runf(4,1); runf(0,10);
        check(d.l1.gems[3] && d.l1.boost==3,"hidden red gem arms three charged jumps");
        d.l1.boost=0; place_pair(560,440,300,208); runf(0,2);
        runf(4,1); runf(0,48);
        check(ax==560 && ay==440 && d.l1.grounded[0],"normal jump cannot climb the middle step");
        d.l1.boost=3; place_pair(560,440,300,208); runf(0,2);
        runf(4,1); runf(0,12); runf(1,8); runf(0,24);
        check(ax==544 && ay==356 && d.l1.grounded[0] && d.l1.boost==2,"charged jump climbs the middle step");
        runf(4,1); runf(0,58);
        check(d.l1.boost==1 && ax==544 && ay==356,"second charge spent");
        runf(4,1); runf(0,58);
        check(d.l1.boost==0 && ax==544 && ay==356,"third charge spent");
        runf(4,1); runf(0,50);
        check(d.l1.boost==0 && ax==544 && ay==356,"normal jump again after the charges");
        // Doors need the right colour centre.
        place_pair(70,357,30,357); runf(0,1);
        check(st==2 && !d.l1.red_ok && !d.l1.blue_ok,"swapped doors");
        place_pair(30,357,70,357); runf(0,1);
        check(st==4 && d.l1.red_ok && d.l1.blue_ok,"own doors");
        btn; check(!d.active && d.state==0,"win to menu again");
        press(512);
        check(d.active && d.one && st==1 && d.l1.gems==0 && d.l1.ax==80 && seconds==90,"fresh level one");
        runf(2,1);
        // Lever and water elevator.
        check(d.l1.elev_y==224 && d.l1.elev_up,"lift docked");
        place_pair(466,440,495,208); runf(0,1);
        check(!d.l1.elev_up,"lever lowered");
        peek(10'd473,10'd431); check(pv==24'hf0a8ff,"pulled lever mirrors in place");
        runf(0,120);
        check(d.l1.elev_y==334 && by==318,"lift carries rider down");
        runf(0,30); check(!d.l1.elev_up,"lever stays latched");
        place_pair(450,440,495,318); runf(0,2);
        d.l1.lever_fired=0; place_pair(466,440,495,318); runf(0,1);
        check(d.l1.elev_up,"lever reentry raises");
        runf(0,120);
        check(d.l1.elev_y==224 && by==208,"lift carries rider up");
        // Pause freezes physics and timer.
        place_pair(200,208,300,208); runf(0,2);
        press(512); check(st==7,"pause");
        elapsed_before=d.l1.elapsed; frozen=sample(); runf(6,90);
        check(st==7 && frozen===sample() && elapsed_before==d.l1.elapsed,"manual freeze");
        press(512); runf(0,1); check(st==2 && d.l1.elapsed!=elapsed_before,"resume");
        $display("FOREST_MECHANISMS_PASS");
        // Ninety second limit.
        btn; runf(2,1); place_pair(250,208,300,208);
        runf(0,5357); check(st==2 && seconds==1,"before timeout");
        runf(0,1); check(st==5 && seconds==0 && d.l1.gems==0,"90 seconds");
        btn; check(!d.active && d.state==0,"lost to menu");
        press(512); check(d.active && d.one && st==1 && seconds==90 && d.l1.box_x==58,"fresh level one");
        $display("FOREST_TIMEOUT_PASS");
        $display("TEST_PASS"); $finish;
    end
endmodule
