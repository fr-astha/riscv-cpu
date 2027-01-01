`timescale 1ns/1ps

module regfile_tb;
    // 1. Signals: reg for inputs you drive, wire for outputs you observe
    reg         clk = 0;
    reg         we;
    reg  [4:0]  rs1_addr, rs2_addr, rd_addr;
    reg  [31:0] wd;
    wire [31:0] rs1_data, rs2_data;
    integer     errors = 0;

    // 2. Instantiate the design under test
    reg_file dut (
        .clk(clk), .we(we),
        .rs1_addr(rs1_addr), .rs2_addr(rs2_addr),
        .rd_addr(rd_addr), .wd(wd),
        .rs1_data(rs1_data), .rs2_data(rs2_data)
    );

    // 3. Clock: period 10 ns
    always #5 clk = ~clk;

    // Helper: write one register (inputs change on negedge, captured at posedge)
    task write_reg(input [4:0] addr, input [31:0] data);
        begin
            @(negedge clk);
            we = 1; rd_addr = addr; wd = data;
            @(negedge clk);
            we = 0;
        end
    endtask

    // Helper: compare actual vs expected and print PASS/FAIL
    task check(input [31:0] actual, input [31:0] expected, input [255:0] name);
        begin
            if (actual !== expected) begin
                $display("FAIL %0s: got=%h expected=%h", name, actual, expected);
                errors = errors + 1;
            end else
                $display("PASS %0s", name);
        end
    endtask

    // 4. Test sequence
    initial begin
        $dumpfile("regfile.vcd");
        $dumpvars(0, regfile_tb);
        we = 0; rs1_addr = 0; rs2_addr = 0; rd_addr = 0; wd = 0;

        // Test 1: write x5, read back on both ports
        write_reg(5, 32'hDEADBEEF);
        rs1_addr = 5; rs2_addr = 5; #1;
        check(rs1_data, 32'hDEADBEEF, "T1 x5 on port 1");
        check(rs2_data, 32'hDEADBEEF, "T1 x5 on port 2");

        // Test 2: x0 must stay 0 even if we try to write it
        write_reg(0, 32'hFFFFFFFF);
        rs1_addr = 0; rs2_addr = 0; #1;
        check(rs1_data, 32'h0, "T2 x0 port 1");
        check(rs2_data, 32'h0, "T2 x0 port 2");

        // Test 3: we=0 must block the write
        write_reg(7, 32'hAAAAAAAA);          // put a known value in x7
        @(negedge clk);
        we = 0; rd_addr = 7; wd = 32'h55555555;   // try to overwrite with we=0
        @(negedge clk);
        rs1_addr = 7; #1;
        check(rs1_data, 32'hAAAAAAAA, "T3 write blocked when we=0");

        // Test 4: registers are independent
        write_reg(1, 32'h11111111);
        write_reg(2, 32'h22222222);
        write_reg(3, 32'h33333333);
        rs1_addr = 1; #1; check(rs1_data, 32'h11111111, "T4 x1");
        rs1_addr = 2; #1; check(rs1_data, 32'h22222222, "T4 x2");
        rs1_addr = 3; #1; check(rs1_data, 32'h33333333, "T4 x3");

        // Test 5: two different registers read at the same time
        rs1_addr = 1; rs2_addr = 2; #1;
        check(rs1_data, 32'h11111111, "T5 port 1 = x1");
        check(rs2_data, 32'h22222222, "T5 port 2 = x2");

        // Test 6: read-during-write returns OLD value until the clock edge
        write_reg(9, 32'hAAAA0000);          // old value
        @(negedge clk);
        we = 1; rd_addr = 9; wd = 32'hBBBB1111;   // new value, not yet clocked
        rs1_addr = 9; #1;
        check(rs1_data, 32'hAAAA0000, "T6 old value before clock edge");
        @(negedge clk);                      // posedge has now happened
        we = 0; #1;
        check(rs1_data, 32'hBBBB1111, "T6 new value after clock edge");

        // Summary
        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule