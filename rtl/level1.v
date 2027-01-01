// Level one: the forest temple. It owns its map, clock enables, actors, crate,
// gate pair, seesaw, water elevator and lever. No legacy gameplay port is reused.
module forest(input clk, reset, tick, input [5:0] keys, input enter,
    input [9:0] px, py, output reg [2:0] state, output reg [6:0] seconds,
    output [23:0] rgb);
    `include "level1_map.vh"
    reg [5:0] phase;
    reg [9:0] x[0:1];
    reg [8:0] y[0:1];
    reg [2:0] act[0:1], buffer_count[0:1], grace[0:1];
    reg signed [15:0] vy[0:1];
    reg [7:0] frac[0:1];
    reg [1:0] face, grounded;
    reg signed [5:0] dy;
    reg [1:0] dx;
    reg [9:0] box_x;
    reg [8:0] box_y, elev_y;
    reg elev_up, lever_fired;
    reg [7:0] gems;
    reg [1:0] boost;
    reg [5:0] anim;
    reg [4:0] freeze;
    reg [24:0] elapsed;
    reg [1:0] pending, prev;
    reg pause_request;
    // Real seesaw: a rigid 192 px plank pivoting at (256,403). tilt_mag 0..53
    // is the end drop in pixels, tilt_neg=1 lowers the left end; the plank's
    // horizontal span shrinks as it swings so the board never changes length.
    // At rest it leans on the right ground stop (mag 53, neg 0), matching the
    // reference art.
    reg [6:0] tilt_mag;
    reg tilt_neg;
    wire [1:0] jump={keys[5],keys[2]};
    wire [1:0] tapped=pending | (jump & ~prev);
    wire [9:0] ax=x[0], bx=x[1];
    wire [8:0] ay=y[0], by=y[1];
    wire [9:0] acx=ax+10'd8, bcx=bx+10'd8;
    wire [9:0] afoot={1'b0,ay}+10'd16, bfoot={1'b0,by}+10'd16;

    // Vertical surface shared by both actors: the moving plank inside its
    // span and the fixed ramps elsewhere. The plank returns 0 off its span.
    function [9:0] surf_y;
        input [9:0] xx;
        input [6:0] mag;
        input neg;
        begin
            if(xx>=10'd160 && xx<=10'd352) surf_y=seesaw_y(xx,mag,neg);
            else surf_y=ramp_y(xx);
        end
    endfunction

    // The yellow floor plate needs three units of weight: a player is one and
    // the stone crate is three, so only the crate can press it down.
    wire pad_y_a=afoot==MID && ax<PADY_R && ax+16>PADY_L;
    wire pad_y_b=bfoot==MID && bx<PADY_R && bx+16>PADY_L;
    wire pad_y_box={1'b0,box_y}+10'd48==MID && box_x<PADY_R && box_x+BOX_W>PADY_L;
    wire [2:0] pad_y_weight={2'b0,pad_y_a}+{2'b0,pad_y_b}+(pad_y_box ? 3'd3 : 3'd0);
    wire yellow_pad=pad_y_weight>=3'd3;
    wire pad_g_a=afoot==L2Y && ax<PADG_R && ax+16>PADG_L;
    wire pad_g_b=bfoot==L2Y && bx<PADG_R && bx+16>PADG_L;
    wire green_pad=pad_g_a || pad_g_b;
    // The middle pillar gate opens from the yellow weight plate or the green
    // plate on the upper ledge; there is no gate on the start ledge any more.
    wire gate_green_closed=!(yellow_pad || green_pad);
    wire red_ok=at_door(ax,ay,RED_DOOR), blue_ok=at_door(bx,by,BLUE_DOOR);
    wire lever=(afoot==FLOOR && ax+16>LEVER && ax<LEVER+LEVER_W) ||
               (bfoot==FLOOR && bx+16>LEVER && bx<LEVER+LEVER_W);
    wire lever_horizontal=keys[1] || keys[0] || keys[4] || keys[3];
    wire lever_idle=lever && !lever_horizontal;

    // Crate position and its contacts with the plank and the basin slide.
    wire [9:0] bctr=box_x+10'd12;
    wire [9:0] bbot={1'b0,box_y}+10'd48;
    wire [9:0] box_sy=seesaw_y(bctr,tilt_mag,tilt_neg);
    wire box_bd=box_sy!=0;
    wire box_on_board=box_bd && bbot==box_sy;
    wire [9:0] slide_y=ramp_y(bctr);
    wire box_on_slide=bctr>=10'd420 && bctr<=10'd452 && bbot==slide_y;

    // Seesaw weight balance. A player weighs 1, the crate weighs 3; a player
    // standing on the crate counts on the crate's side of the pivot.
    wire [9:0] a_bd_y=seesaw_y(acx,tilt_mag,tilt_neg);
    wire [9:0] b_bd_y=seesaw_y(bcx,tilt_mag,tilt_neg);
    wire a_on_board=a_bd_y!=0 && afoot==a_bd_y;
    wire b_on_board=b_bd_y!=0 && bfoot==b_bd_y;
    wire a_on_crate=(afoot=={1'b0,box_y}) && ax<box_x+BOX_W && ax+16>box_x;
    wire b_on_crate=(bfoot=={1'b0,box_y}) && bx<box_x+BOX_W && bx+16>box_x;
    wire box_left=box_on_board && bctr<10'd256;
    wire box_right=box_on_board && bctr>=10'd256;
    wire a_left=(a_on_board && acx<10'd256) || (a_on_crate && box_left);
    wire a_right=(a_on_board && acx>=10'd256) || (a_on_crate && box_right);
    wire b_left=(b_on_board && bcx<10'd256) || (b_on_crate && box_left);
    wire b_right=(b_on_board && bcx>=10'd256) || (b_on_crate && box_right);
    wire [2:0] w_left={2'b0,a_left}+{2'b0,b_left}+(box_left ? 3'd3 : 3'd0);
    wire [2:0] w_right={2'b0,a_right}+{2'b0,b_right}+(box_right ? 3'd3 : 3'd0);
    wire want_left=w_left>w_right;
    wire same_dir=tilt_neg==want_left;
    wire [6:0] mag_inc=(tilt_mag>=7'd50) ? 7'd53 : tilt_mag+7'd3;
    wire [6:0] mag_dec=(tilt_mag>7'd6) ? (tilt_mag==7'd53 ? 7'd51 : tilt_mag-7'd3) : 7'd0;
    wire [6:0] mag_next=same_dir ? mag_inc : mag_dec;
    wire neg_next=same_dir ? tilt_neg : ((tilt_mag>7'd6) ? tilt_neg : want_left);
    // A body standing under the plank props it up: never swing the board down
    // onto a free body, so nobody ends up caught inside the seesaw.
    wire [9:0] sy_an=seesaw_y(acx,mag_next,neg_next);
    wire [9:0] sy_bn=seesaw_y(bcx,mag_next,neg_next);
    wire [9:0] sy_boxn=seesaw_y(bctr,mag_next,neg_next);
    wire a_free=!(a_on_board || (a_on_crate && box_on_board));
    wire b_free=!(b_on_board || (b_on_crate && box_on_board));
    wire a_in_new=(sy_an!=0) && ({1'b0,ay}<sy_an+10'd8) && ({1'b0,ay}+10'd16>sy_an);
    wire b_in_new=(sy_bn!=0) && ({1'b0,by}<sy_bn+10'd8) && ({1'b0,by}+10'd16>sy_bn);
    wire a_in_cur=(a_bd_y!=0) && ({1'b0,ay}<a_bd_y+10'd8) && ({1'b0,ay}+10'd16>a_bd_y);
    wire b_in_cur=(b_bd_y!=0) && ({1'b0,by}<b_bd_y+10'd8) && ({1'b0,by}+10'd16>b_bd_y);
    wire tilt_stall=(a_free && a_in_new && !a_in_cur) ||
                    (b_free && b_in_new && !b_in_cur);

    // Water elevator. Both riders and the whole stack are checked before a
    // one pixel move, exactly like the temple lift.
    wire descending=!elev_up;
    wire [8:0] to_elev=descending ? elev_y+1'b1 : elev_y-1'b1;
    wire move_elev=descending ? elev_y<ELEV_LOW : elev_y>ELEV_TOP;
    wire aligned=ax<bx+16 && bx<ax+16;
    wire ride0=ax<ELEV_X+ELEV_W && ax+16>ELEV_X && afoot>=elev_y-1 && afoot<=elev_y+1;
    wire ride1=bx<ELEV_X+ELEV_W && bx+16>ELEV_X && bfoot>=elev_y-1 && bfoot<=elev_y+1;
    wire carry0=ride0 || (ride1 && aligned && afoot==bfoot);
    wire carry1=ride1 || (ride0 && aligned && bfoot==afoot);
    wire [8:0] na=carry0 ? (descending ? ay+1'b1 : ay-1'b1) : ay;
    wire [8:0] nb=carry1 ? (descending ? by+1'b1 : by-1'b1) : by;
    wire clear_lift=!rock(ax,na,16,16) && !rock(bx,nb,16,16) &&
         (gate_green_closed ? !rect(ax,na,16,16,GRN_L,GRN_T,GRN_R,GRN_B) &&
                              !rect(bx,nb,16,16,GRN_L,GRN_T,GRN_R,GRN_B) : 1'b1) &&
         !rect(ax,na,16,16,bx,nb,bx+16,nb+16) &&
         !rect(ax,na,16,16,box_x,box_y,box_x+BOX_W,box_y+BOX_H) &&
         !rect(bx,nb,16,16,box_x,box_y,box_x+BOX_W,box_y+BOX_H);

    // One datapath for both actors. Each actor has a setup cycle, three
    // horizontal probes and eight vertical probes, one pixel each.
    wire id=phase>=17;
    wire [5:0] sub=id ? phase-17 : phase-5;
    wire [9:0] xx=x[id], ox=x[!id];
    wire [8:0] yy=y[id], oy=y[!id];
    wire [2:0] action=act[id];
    wire setup_actor=sub==0, horizontal=sub>=1 && sub<=3;
    wire [9:0] nx=horizontal ? (action[1] ? xx+1'b1 : xx-1'b1) : xx;
    wire [8:0] ny=horizontal ? yy : (!setup_actor && dy<0 ? yy-1'b1 : yy+1'b1);
    wire [9:0] nfoot={1'b0,ny}+10'd16;
    wire wall=rock(nx,ny,16,16) ||
              rect(nx,ny,16,16,ELEV_X,elev_y,ELEV_X+ELEV_W,elev_y+ELEV_H) ||
              (gate_green_closed && rect(nx,ny,16,16,GRN_L,GRN_T,GRN_R,GRN_B));
    wire crate_overlap=rect(xx,yy,16,16,box_x,box_y,box_x+BOX_W,box_y+BOX_H);
    wire escape_left=box_x>=16 && !rock(box_x-16,yy,16,16) &&
                     !rect(box_x-16,yy,16,16,ox,oy,ox+16,oy+16);
    wire escape_right=box_x+BOX_W<=608 && !rock(box_x+BOX_W,yy,16,16) &&
                      !rect(box_x+BOX_W,yy,16,16,ox,oy,ox+16,oy+16);
    // If a teammate waited on a spawn, allow separation until disjoint.
    wire body=rect(nx,ny,16,16,ox,oy,ox+16,oy+16) &&
              !rect(xx,yy,16,16,ox,oy,ox+16,oy+16);
    wire crate=rect(nx,ny,16,16,box_x,box_y,box_x+BOX_W,box_y+BOX_H);
    wire crate_top=(nfoot=={1'b0,box_y}) && (nx<box_x+BOX_W) && (nx+16>box_x);
    // Ramps and the seesaw plank are solid thin bands: the probe column is
    // the body centre and the band spans [rtop, rtop+rthick) with the drawn
    // thickness. Bodies rest on top and bump their heads from below, and the
    // plank also blocks sideways entry, so a body cannot wander into the low
    // wedge under the board where the plank would then pass through it.
    wire [9:0] rcol=nx+10'd8;
    wire [9:0] rtop=surf_y(rcol,tilt_mag,tilt_neg);
    wire [4:0] rthick=(rcol>=10'd160 && rcol<=10'd352) ? 5'd8 :
                      (rcol>=10'd382 && rcol<=10'd406) ? 5'd13 : 5'd8;
    wire ramp_support=rtop!=0 && nfoot>=rtop && nfoot<=rtop+4;
    wire ramp_step=rtop!=0 && nfoot>rtop && (nfoot-rtop)<=6'd5;
    wire ramp_land=rtop!=0 && nfoot>rtop && yy+16<=rtop;
    // Body rows [y, y+16) against the band at the probe column.
    wire band_n=(rtop!=0) && ({1'b0,yy}<rtop+{5'b0,rthick}) &&
                ({1'b0,yy}+10'd16>rtop);
    wire band_y=(rtop!=0) && ({1'b0,ny}<rtop+{5'b0,rthick}) &&
                ({1'b0,ny}+10'd16>rtop);
    wire ramp_block=band_y && !band_n;
    // Side entry into the moving plank only (the pool bank and centre ramp
    // keep their one-way top, which lets a body walk along the crate top).
    wire [9:0] psy=seesaw_y(rcol,tilt_mag,tilt_neg);
    wire [9:0] pcy=seesaw_y(xx+10'd8,tilt_mag,tilt_neg);
    wire pband_y=(psy!=0) && ({1'b0,ny}<psy+10'd8) && ({1'b0,ny}+10'd16>psy);
    wire pband_n=(pcy!=0) && ({1'b0,yy}<pcy+10'd8) && ({1'b0,yy}+10'd16>pcy);
    wire plank_side=pband_y && !pband_n && !ramp_step;
    wire supported=wall || crate || crate_top || ramp_support ||
                   (body && oy==yy+16 && grounded[!id] && vy[!id]==0);
    // A grounded body walking down a slope snaps to the plank below it.
    wire ramp_snap=!supported && grounded[id] && vy[id]>=0 && rtop!=0 &&
                   rtop>=yy+16 && rtop<=yy+16+10'd6;
    wire launch=(supported || grace[id]!=0) && (action[2] || buffer_count[id]!=0);
    wire signed [15:0] prior=vy[id];
    // Same feel as the temple, with a slightly higher arc so a player can
    // climb the three-unit crate (48 px tall) in one jump. The hidden red gem
    // by the basin column (gem 3) grants the fire actor three charged jumps;
    // only that gem arms it and the gem art stays unchanged.
    wire boost_jump=(id==0) && launch && boost!=0;
    wire signed [15:0] speed=launch ? (boost_jump ? -16'sd2240 : -16'sd1760) :
                          prior>=1946 ? 16'sd2048 :
                          prior + (prior[15] ? 16'sd102 : 16'sd60);
    wire signed [15:0] travel=speed+$signed({8'b0,frac[id]});
    wire [9:0] push_x=action[1] ? box_x+1'b1 : box_x-1'b1;
    wire [9:0] push_c=push_x+10'd12;
    wire [9:0] push_sy=seesaw_y(push_c,tilt_mag,tilt_neg);
    wire push_bd=push_sy!=0;
    wire [9:0] push_by=push_bd ? push_sy : bbot;
    wire push_near=push_bd && ((push_by>=bbot) ? (push_by-bbot<=10'd3)
                                               : (bbot-push_by<=10'd3));
    wire push_hits_bd=push_bd && !push_near && (bbot>push_by) &&
                      (bbot<push_by+10'd56);
    wire push_snap_bd=push_bd && (box_on_board || push_near);
    wire [8:0] push_yy=push_snap_bd ? (push_by-10'd48) : box_y;
    wire push_gate=gate_green_closed &&
                   rect(push_x,push_yy,BOX_W,BOX_H,GRN_L,GRN_T,GRN_R,GRN_B);
    // The pushing actor is adjacent to the crate, so only the other actor
    // blocks its destination.
    wire push_clear=push_x>=32 && push_x+BOX_W<=624 && !push_hits_bd &&
              !rock(push_x,push_yy,BOX_W,BOX_H) && !push_gate &&
              !rect(push_x,push_yy,BOX_W,BOX_H,id ? ox : ax,id ? oy : ay,
                    (id ? ox : ax)+16,(id ? oy : ay)+16);
    // Crate gravity and landings (phases 3 and 4, two steps per frame).
    wire [9:0] bstep2={1'b0,box_y}+10'd2;
    wire box_rock1=rock(box_x,{1'b0,box_y}+10'd1,BOX_W,BOX_H);
    wire box_rock2=rock(box_x,bstep2,BOX_W,BOX_H);
    wire box_act1=rect(box_x,{1'b0,box_y}+10'd1,BOX_W,BOX_H,ax,ay,ax+16,ay+16) ||
                  rect(box_x,{1'b0,box_y}+10'd1,BOX_W,BOX_H,bx,by,bx+16,by+16);
    wire box_act2=rect(box_x,bstep2,BOX_W,BOX_H,ax,ay,ax+16,ay+16) ||
                  rect(box_x,bstep2,BOX_W,BOX_H,bx,by,bx+16,by+16);
    wire bd_below=box_bd && bbot<box_sy;
    wire sl_below=bctr>=10'd420 && bctr<=10'd452 && bbot<slide_y;
    wire bd_land1=bd_below && bbot+10'd1>=box_sy;
    wire bd_land2=bd_below && bbot+10'd2>=box_sy;
    wire sl_land1=sl_below && bbot+10'd1>=slide_y;
    wire sl_land2=sl_below && bbot+10'd2>=slide_y;
    wire [9:0] sbox_x=box_x-10'd1;
    wire [9:0] sctr=sbox_x+10'd12;
    wire s_in=sctr>=10'd420 && sctr<=10'd452;
    wire [9:0] s_surf=ramp_y(sctr);
    wire [9:0] s_top=s_surf-10'd48;
    wire s_clear=sbox_x>=16 && s_in && !rock(sbox_x,s_top,BOX_W,BOX_H) &&
                 !rect(sbox_x,s_top,BOX_W,BOX_H,ax,ay,ax+16,ay+16) &&
                 !rect(sbox_x,s_top,BOX_W,BOX_H,bx,by,bx+16,by+16);
    // The crate returns home only when it leaves the frame or touches liquid.
    wire box_fire_mid=(bbot==MID) && box_x<LAVA_R && box_x+BOX_W>LAVA_L;
    wire box_fire_pit=(bbot==FLOOR) && box_x<PIT_R && box_x+BOX_W>PIT_L;
    wire box_water=(bbot==FLOW_B) && box_x>=FLOW && box_x+BOX_W<=FLOW_R;
    wire lost_box=box_x<16 || box_x+BOX_W>624 || box_y<16 || bbot>FLOOR ||
                  box_fire_mid || box_fire_pit || box_water;
    wire home_free=!rect(BOX_HOME_X,BOX_HOME_Y,BOX_W,BOX_H,ax,ay,ax+16,ay+16) &&
                   !rect(BOX_HOME_X,BOX_HOME_Y,BOX_W,BOX_H,bx,by,bx+16,by+16);
    // The two actors use one contact rule, parameterized by affinity.
    function fatal_pool;
        input [1:0] surface, element;
        begin fatal_pool=surface!=DRY && surface!=element; end
    endfunction
    wire [1:0] la=liquid(ax,afoot,16), lb=liquid(bx,bfoot,16);
    wire dead_a=fatal_pool(la,FIRE), dead_b=fatal_pool(lb,WATER);
    wire [25:0] next_time={1'b0,elapsed}+26'd420000;
    wire timeout=next_time>=25000000 && seconds==1;
    integer i;
    always @(posedge clk) begin
        prev<=jump;
        if(reset) begin
            x[0]<=RED_X; x[1]<=BLUE_X; y[0]<=SPAWN_Y; y[1]<=SPAWN_Y;
            face<=3; grounded<=3; phase<=0; dy<=0; dx<=0;
            for(i=0;i<2;i=i+1) begin
                vy[i]<=0; frac[i]<=0; buffer_count[i]<=0; grace[i]<=0; act[i]<=0;
            end
            elev_y<=ELEV_TOP; elev_up<=1; lever_fired<=0;
            box_x<=BOX_HOME_X; box_y<=BOX_HOME_Y;
            tilt_mag<=7'd53; tilt_neg<=0;
            state<=READY; pending<=0; prev<=0; pause_request<=0;
            gems<=0; boost<=0; freeze<=0; anim<=0; elapsed<=0; seconds<=90;
        end else begin
            if(state==PLAY || state==READY) pending<=tapped;
            if(enter && state==PLAY) pause_request<=1;
            // Do not suspend a partly committed physics frame.
            if(state==HOLD && enter) state<=PLAY;
            else if(phase==0 && state==PLAY && (enter || pause_request)) begin
                state<=HOLD; pause_request<=0; pending<=0;
            end else if(phase==0 && tick) begin
                if(state==PLAY || state==DEAD) begin
                    if(next_time>=25000000) begin
                        elapsed<=next_time-25000000;
                        seconds<=seconds-1'b1;
                    end else elapsed<=next_time[24:0];
                end
                if((state==PLAY || state==DEAD) && timeout) begin
                    state<=LOST; gems<=0; boost<=0; pending<=0;
                end else if(state==DEAD) begin
                    freeze<=freeze-1'b1;
                    if(freeze==1) state<=PLAY;
                end else if(state==PLAY || (state==READY && (|keys || |tapped))) begin
                    state<=PLAY; phase<=1; pending<=0; anim<=anim+1'b1;
                    act[0]<={tapped[0],keys[1:0]};
                    act[1]<={tapped[1],keys[4:3]};
                end
            end else if(phase!=0) begin
                phase<=phase+1'b1;
                if(phase==1) begin
                    if(move_elev && clear_lift) begin
                        y[0]<=na; y[1]<=nb; elev_y<=to_elev;
                    end
                end else if(phase==2) begin
                    // Tilt the plank toward the heavier side and carry riders.
                    // A free body under the descending end props the board up
                    // instead of being swept into it.
                    if(!tilt_stall) begin
                        tilt_mag<=mag_next;
                        tilt_neg<=neg_next;
                        if(a_on_board && sy_an!=0)
                            y[0]<=sy_an-10'd16;
                        else if(a_on_crate && box_on_board && sy_boxn!=0)
                            y[0]<=sy_boxn-10'd64;
                        if(b_on_board && sy_bn!=0)
                            y[1]<=sy_bn-10'd16;
                        else if(b_on_crate && box_on_board && sy_boxn!=0)
                            y[1]<=sy_boxn-10'd64;
                        if(box_on_board && sy_boxn!=0)
                            box_y<=sy_boxn-10'd48;
                    end
                end else if(phase==3 || phase==4) begin
                    if(lost_box) begin
                        if(home_free) begin
                            box_x<=BOX_HOME_X; box_y<=BOX_HOME_Y;
                        end
                    end else if(box_on_board) begin
                        // Held by friction on the plank and carried above.
                    end else if(box_on_slide) begin
                        if(sbox_x>=16) begin
                            if(s_in) begin
                                if(s_clear) begin
                                    box_x<=sbox_x; box_y<=s_top[8:0];
                                end
                            end else begin
                                box_x<=sbox_x;
                            end
                        end
                    end else if(box_rock1 || box_act1) begin
                        // At rest on rock or held above an actor.
                    end else if(bd_land1) begin
                        box_y<=box_sy-10'd48;
                    end else if(sl_land1) begin
                        box_y<=slide_y-10'd48;
                    end else if(bd_land2) begin
                        box_y<=box_sy-10'd48;
                    end else if(sl_land2) begin
                        box_y<=slide_y-10'd48;
                    end else if(box_rock2 || box_act2) begin
                        box_y<=box_y+10'd1;
                    end else begin
                        box_y<=box_y+10'd2;
                    end
                end else if(phase<=28) begin
                    if(setup_actor) begin
                        if(action[1]^action[0]) face[id]<=action[1];
                        dx<=(action[1]^action[0]) ? 2 : 0;
                        if(launch && !id && boost!=0) boost<=boost-2'd1;
                        buffer_count[id]<=launch ? 0 : action[2] ? 6 :
                                        buffer_count[id]!=0 ? buffer_count[id]-1'b1 : 0;
                        grace[id]<=launch ? 0 : supported ? 4 :
                                   grace[id]!=0 ? grace[id]-1'b1 : 0;
                        grounded[id]<=(supported || ramp_snap) && !launch;
                        if(crate_overlap && escape_left) begin
                            x[id]<=box_x-16;
                            vy[id]<=0; frac[id]<=0; dy<=0;
                        end else if(crate_overlap && escape_right) begin
                            x[id]<=box_x+BOX_W;
                            vy[id]<=0; frac[id]<=0; dy<=0;
                        end else if(supported && !launch && prior>=0) begin
                            vy[id]<=0; frac[id]<=0; dy<=0;
                        end else if(ramp_snap && !launch) begin
                            y[id]<=rtop-10'd16;
                            vy[id]<=0; frac[id]<=0; dy<=0;
                        end else begin
                            vy[id]<=speed; frac[id]<=travel[7:0]; dy<=travel[13:8];
                        end
                    end else if(horizontal && dx!=0) begin
                        dx<=dx-1'b1;
                        if(!wall && !body && !plank_side && (!crate || (push_clear && dy==0))) begin
                            x[id]<=nx;
                            if(crate && dy==0) begin
                                box_x<=push_x;
                                box_y<=push_yy;
                            end
                            if(ramp_step) y[id]<=rtop-10'd16;
                        end
                    end else if(!horizontal && dy!=0) begin
                        if(wall || body || crate || ramp_land || ramp_block) begin
                            if(ramp_land) begin
                                y[id]<=rtop-10'd16;
                                grounded[id]<=1;
                            end else grounded[id]<=dy>0 && (!body || (grounded[!id] && vy[!id]==0));
                            dy<=0; vy[id]<=0; frac[id]<=0;
                        end else begin
                            y[id]<=ny; dy<=dy<0 ? dy+1 : dy-1;
                        end
                    end
                end else begin
                    phase<=0;
                    if(!lever) lever_fired<=0;
                    if(state==PLAY && lever_idle && !lever_fired) begin
                        elev_up<=~elev_up;
                        lever_fired<=1;
                    end
                    for(i=0;i<8;i=i+1)
                        if(rect(i<4 ? ax : bx,i<4 ? ay : by,16,16,
                            gem_x(i)-8,gem_y(i)-8,gem_x(i)+8,gem_y(i)+8)) gems[i]<=1;
                    // Gem 3 (the red gem beside the basin column) arms three
                    // charged fire jumps the first time it is taken.
                    if(!gems[3] && rect(ax,ay,16,16,
                        gem_x(3)-8,gem_y(3)-8,gem_x(3)+8,gem_y(3)+8)) boost<=2'd3;
                    if(dead_a || dead_b) begin
                        state<=DEAD; freeze<=30; pending<=0; pause_request<=0;
                        for(i=0;i<2;i=i+1) if(i==0 ? dead_a : dead_b) begin
                            x[i]<=i==0 ? RED_X : BLUE_X; y[i]<=SPAWN_Y;
                            vy[i]<=0; frac[i]<=0; grounded[i]<=1; face[i]<=1;
                            buffer_count[i]<=0; grace[i]<=0; act[i]<=0;
                            if(i==0) boost<=0;
                        end
                    end else if(red_ok && blue_ok) state<=WIN;
                end
            end
        end
    end
    wire [1:0] ma=grounded[0] ? {1'b0,act[0][0]^act[0][1]} : vy[0][15] ? 2 : 3;
    wire [1:0] mb=grounded[1] ? {1'b0,act[1][0]^act[1][1]} : vy[1][15] ? 2 : 3;
    forest_view view(clk,px,py,ax,ay,bx,by,face,ma,mb,anim,box_x,box_y,elev_y,
                     tilt_mag,tilt_neg,gate_green_closed,
                     yellow_pad,green_pad,elev_up,red_ok,blue_ok,gems,seconds,state,rgb);
endmodule
