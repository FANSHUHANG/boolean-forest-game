`timescale 1ns/1ps
module tb_navigation;
    reg pixel=0, reset=1, tick=0, restart=0, level_back=0, bars=0;
    reg [9:0] keys=0, px=0, py=0;
    wire [7:0] seconds;
    wire level2_mode;
    wire [23:0] rgb;
    always #5 pixel=!pixel;
    game_scene dut(pixel,reset,tick,keys,restart,level_back,bars,px,py,seconds,level2_mode,rgb);

    task press_level_back;
        begin
            level_back=1; repeat(2) @(posedge pixel);
            level_back=0; repeat(3) @(posedge pixel);
        end
    endtask
    task press_restart;
        begin
            restart=1; repeat(2) @(posedge pixel);
            restart=0; repeat(3) @(posedge pixel);
        end
    endtask
    task select_level(input integer n);
        begin
            keys=0;
            if(n==1) keys[6]=1;
            else if(n==2) keys[7]=1;
            else keys[8]=1;
            repeat(2) @(posedge pixel); keys=0; repeat(2) @(posedge pixel);
            keys[9]=1; repeat(2) @(posedge pixel); keys=0; repeat(3) @(posedge pixel);
        end
    endtask
    initial begin
        repeat(4) @(posedge pixel); reset=0; repeat(3) @(posedge pixel);
        if(dut.state!==0) $fatal(1,"navigation did not reset to menu");
        select_level(1);
        if(dut.state!==1 || dut.selected!==0) $fatal(1,"level one did not start");
        press_level_back;
        if(dut.state!==0 || dut.active!==0) $fatal(1,"level back did not return to menu");
        select_level(3);
        if(dut.state!==1 || dut.selected!==2) $fatal(1,"level three did not start");
        press_restart;
        if(dut.state!==1 || dut.core.size_a!==0 || dut.core.size_b!==0)
            $fatal(1,"restart did not reset the current level");
        press_level_back;
        if(dut.state!==0 || dut.active!==0) $fatal(1,"level back failed after restart");
        $display("NAVIGATION_REGRESSION_PASS");
        $finish;
    end
    initial begin #100000; $fatal(1,"navigation watchdog"); end
endmodule
