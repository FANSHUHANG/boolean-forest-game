// Level-two-only JTAG debug helper. Included by level2.v only when
// LEVEL2_DEBUG is defined, so the normal release build does not instantiate
// VIO/ILA or change the existing game ports.
//
// VIO probe map (must stay in sync with scripts/build_level2_debug_2018.tcl):
//   probe_out0  [0]     dbg_enable
//   probe_out1  [15:0]  dbg_launch      (signed Q8.8, default -1568 = 0xF9E0)
//   probe_out2  [15:0]  dbg_g_up        (default 112)
//   probe_out3  [15:0]  dbg_g_down      (default 32)
//   probe_out4  [15:0]  dbg_terminal    (default 2048)
//   probe_out5  [1:0]   dbg_dx          (default 2; 0 falls back to 2)
//   probe_out6  [5:0]   trace_addr
//   probe_out7  [2:0]   trace_word
//   probe_in0   [8:0]   {state[2:0], phase[5:0]}
//   probe_in1   [9:0]   ax
//   probe_in2   [8:0]   ay
//   probe_in3   [15:0]  vy0
//   probe_in4   [7:0]   frac0
//   probe_in5   [1:0]   grounded
//   probe_in6   [9:0]   bx
//   probe_in7   [8:0]   by
//   probe_in8   [15:0]  vy1
//   probe_in9   [7:0]   frac1
//   probe_in10  [9:0]   box_x
//   probe_in11  [8:0]   box_y
//   probe_in12  [5:0]   {dbg_enable, launch, supported, horizontal,
//                        setup_actor, id}
//   probe_in13  [5:0]   dy
//   probe_in14  [15:0]  selected trace word
//   probe_in15  [5:0]   trace_wr (next write index)
module level2_debug(
    input clk,
    input reset,
    input tick,
    input [2:0] state,
    input [5:0] phase,
    input [1:0] grounded,
    input [9:0] ax,
    input [9:0] bx,
    input [8:0] ay,
    input [8:0] by,
    input signed [15:0] vy0,
    input signed [15:0] vy1,
    input [7:0] frac0,
    input [7:0] frac1,
    input [9:0] box_x,
    input [8:0] box_y,
    input launch,
    input supported,
    input horizontal,
    input setup_actor,
    input id,
    input [1:0] dx,
    input signed [5:0] dy,
    output dbg_enable,
    output signed [15:0] dbg_launch,
    output [15:0] dbg_g_up,
    output [15:0] dbg_g_down,
    output [15:0] dbg_terminal,
    output [1:0] dbg_dx
);
    wire dbg_enable_i;
    wire [15:0] dbg_launch_raw;
    wire [15:0] dbg_g_up_raw;
    wire [15:0] dbg_g_down_raw;
    wire [15:0] dbg_terminal_raw;
    wire [1:0] dbg_dx_raw;
    wire [5:0] trace_addr;
    wire [2:0] trace_word;

    assign dbg_enable = dbg_enable_i;
    assign dbg_launch = $signed(dbg_launch_raw);
    assign dbg_g_up = dbg_g_up_raw;
    assign dbg_g_down = dbg_g_down_raw;
    assign dbg_terminal = dbg_terminal_raw;
    assign dbg_dx = dbg_dx_raw;

    // One sample per completed game frame; circular buffer of 64 frames.
    // Each entry is 6 x 16-bit words (word 0 is the least significant word):
    //   w0: {7'b0, ay[8:0]}
    //   w1: vy0[15:0]
    //   w2: {6'b0, launch_seen, grounded[0], frac0[7:0]}
    //   w3: {7'b0, by[8:0]}
    //   w4: vy1[15:0]
    //   w5: {4'b0, state[2:0], grounded[1], frac1[7:0]}
    (* ram_style = "distributed" *) reg [95:0] trace_mem [0:63];
    reg [5:0] trace_wr;
    reg launch_seen;
    reg [95:0] trace_entry;
    reg [15:0] trace_rdata;

    always @(posedge clk) begin
        if (reset) begin
            trace_wr <= 6'd0;
            launch_seen <= 1'b0;
        end else begin
            if ((phase == 6'd5 || phase == 6'd17) && launch)
                launch_seen <= 1'b1;
            if (tick && phase == 6'd0 && (state == 3'd2 || state == 3'd3)) begin
                trace_mem[trace_wr] <= {
                    4'b0, state, grounded[1], frac1, // w5
                    vy1,                             // w4
                    7'b0, by,                        // w3
                    6'b0, launch_seen, grounded[0], frac0, // w2
                    vy0,                             // w1
                    7'b0, ay                         // w0
                };
                trace_wr <= trace_wr + 1'b1;
                launch_seen <= 1'b0;
            end
        end
    end

    always @* begin
        trace_entry = trace_mem[trace_addr];
        case (trace_word)
            3'd0: trace_rdata = trace_entry[15:0];
            3'd1: trace_rdata = trace_entry[31:16];
            3'd2: trace_rdata = trace_entry[47:32];
            3'd3: trace_rdata = trace_entry[63:48];
            3'd4: trace_rdata = trace_entry[79:64];
            3'd5: trace_rdata = trace_entry[95:80];
            default: trace_rdata = 16'h0000;
        endcase
    end

    wire jump_trig = setup_actor && launch;
    wire [18:0] ila0 = {
        jump_trig, phase, state, id, setup_actor, horizontal,
        launch, supported, grounded, dx
    };
    wire [18:0] ila1 = {ax, ay};
    wire [23:0] ila2 = {vy0, frac0};
    wire [18:0] ila3 = {bx, by};
    wire [23:0] ila4 = {vy1, frac1};
    wire [5:0] ila5 = dy;

    level2_vio u_vio (
        .clk(clk),
        .probe_in0({state, phase}),
        .probe_in1(ax),
        .probe_in2(ay),
        .probe_in3(vy0),
        .probe_in4(frac0),
        .probe_in5(grounded),
        .probe_in6(bx),
        .probe_in7(by),
        .probe_in8(vy1),
        .probe_in9(frac1),
        .probe_in10(box_x),
        .probe_in11(box_y),
        .probe_in12({dbg_enable_i, launch, supported, horizontal, setup_actor, id}),
        .probe_in13(dy),
        .probe_in14(trace_rdata),
        .probe_in15(trace_wr),
        .probe_out0(dbg_enable_i),
        .probe_out1(dbg_launch_raw),
        .probe_out2(dbg_g_up_raw),
        .probe_out3(dbg_g_down_raw),
        .probe_out4(dbg_terminal_raw),
        .probe_out5(dbg_dx_raw),
        .probe_out6(trace_addr),
        .probe_out7(trace_word)
    );

    level2_ila u_ila (
        .clk(clk),
        .probe0(ila0),
        .probe1(ila1),
        .probe2(ila2),
        .probe3(ila3),
        .probe4(ila4),
        .probe5(ila5)
    );
endmodule