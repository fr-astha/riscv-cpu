module reg_file (
    input  wire        clk,
    input  wire        we,          // Write Enable
    input  wire [4:0]  rs1_addr,    // Source Register 1 address (5 bits = 32 locations)
    input  wire [4:0]  rs2_addr,    // Source Register 2 address
    input  wire [4:0]  rd_addr,     // Destination Register address
    input  wire [31:0] wd,          // Write Data
    output wire [31:0] rs1_data,    // Read Data 1
    output wire [31:0] rs2_data     // Read Data 2
);

    // 32 registers, each 32 bits wide
    reg [31:0] rf [0:31];

    integer i;
    initial begin
    for (i = 0; i < 32; i = i + 1)
        rf[i] = 32'd0;   // blocking is correct in initial blocks
    end

    // Asynchronous Read (x0 always returns 0)
    assign rs1_data = (rs1_addr == 5'd0) ? 32'd0 : rf[rs1_addr];
    assign rs2_data = (rs2_addr == 5'd0) ? 32'd0 : rf[rs2_addr];

    // Synchronous Write (prevent writing to x0)
    always @(posedge clk) begin
        if (we && (rd_addr != 5'd0)) begin
            rf[rd_addr] <= wd;
        end
    end

endmodule
