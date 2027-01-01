module alu_tb;
    reg  [31:0] a, b;
    reg  [3:0]  alu_ctrl;
    wire [31:0] result;
    wire zero;
    integer errors = 0;

    alu dut (.a(a), .b(b), .alu_ctrl(alu_ctrl), .result(result), .zero(zero));

    task check(input [31:0] expected, input [127:0] name);
        begin
            #1;
            if (result !== expected) begin
                $display("FAIL %0s: a=%h b=%h got=%h expected=%h", name, a, b, result, expected);
                errors = errors + 1;
            end else
                $display("PASS %0s", name);
        end
    endtask

    initial begin
        $dumpfile("alu.vcd"); $dumpvars(0, alu_tb);

        a = 32'd10; b = 32'd5;
        alu_ctrl = 4'b0000; check(32'd15, "ADD");
        alu_ctrl = 4'b0001; check(32'd5,  "SUB");
        alu_ctrl = 4'b0010; check(32'd0,  "AND");
        alu_ctrl = 4'b0011; check(32'd15, "OR");
        alu_ctrl = 4'b0100; check(32'd15, "XOR");

        a = 32'h0000_0001; b = 32'd4;
        alu_ctrl = 4'b0101; check(32'd16, "SLL");

        a = 32'h8000_0000; b = 32'd4;
        alu_ctrl = 4'b0110; check(32'h0800_0000, "SRL");
        alu_ctrl = 4'b0111; check(32'hF800_0000, "SRA");

        a = -32'sd1; b = 32'd1;
        alu_ctrl = 4'b1000; check(32'd1, "SLT signed");
        alu_ctrl = 4'b1001; check(32'd0, "SLTU unsigned");

        a = 32'd7; b = 32'd7;
        alu_ctrl = 4'b0001; #1;
        if (zero !== 1'b1) begin $display("FAIL zero flag"); errors = errors + 1; end

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule