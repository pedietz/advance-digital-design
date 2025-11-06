// Uncomment exactly one of the following lines to select the method
// for reducing the bit-width of the products
`define TRUNCATION
//`define ROUNDING

module FIR_Filter
    #(
         parameter NB_INPUT      = 16, //! Total number of bits of the input sample value
         parameter NBF_INPUT     = 15, //! Number of bits of the fractional part of the input sample value
         parameter NB_OUTPUT     = 16, //! Total number of bits of the output sample value
         parameter NBF_OUTPUT    = 15, //! Number of bits of the fractional part of the output sample value
         parameter NB_COEFF      = 16, //! Total number of bits of the coefficient value
         parameter NBF_COEFF     = 15, //! Number of bits of the fractional part of the coefficient value
         parameter NB_PROD       = 17, //! Number of bits of the product after rounding/truncation
         parameter N_TAPS        =  4  //! Number of FIR filter taps (coefficients)
     )
     (
         output signed [NB_OUTPUT - 1 : 0] o_Data                  , //! Output sample
         input  signed [NB_INPUT  - 1 : 0] i_Data                  , //! Input sample
         input  signed [NB_COEFF  - 1 : 0] i_Coeff [N_TAPS - 1 : 0], //! Coefficients
         input                             i_Enable                , //! Enable
         input                             i_Rst                   , //! Reset
         input                             i_Clk                     //! Clock
     );

    //! Local Parameters
    localparam NBI_COEFF  = NB_COEFF  - NBF_COEFF     ; //! Number of bits of the interger part of the coefficient
    localparam NBI_INPUT  = NB_INPUT  - NBF_INPUT     ; //! Number of bits of the integer part of the input
    localparam NBI_PROD   = NBI_INPUT + NBI_COEFF     ; //! Number of bits of the fractional part of the product
    localparam NBF_PROD   = NB_PROD   - NBI_PROD      ; //! Number of bits of the fractional part of the product
    localparam NB_ADD     = NB_PROD   + $clog2(N_TAPS); //! Number of bits of the adder output (additional bits for overflow)
    localparam NBF_ADD    = NBF_PROD                  ; //! Number of bits of the fractional part of the adder output
    localparam NBI_ADD    = NB_ADD    - NBF_ADD       ; //! Number of bits of the integer part of the adder output
    localparam NBI_OUTPUT = NB_OUTPUT - NBF_OUTPUT    ; //! Number of bits of the integer part of the output
    localparam NB_SAT     = NBI_ADD   - NBI_OUTPUT    ; //! Number of bits for saturation

    //! Internal Signals
    reg  signed [NB_INPUT            - 1 : 0] r_Shift     [N_TAPS - 1 : 1]; //! Registers of shift-register
    wire signed [NB_INPUT + NB_COEFF - 1 : 0] w_Prod_Full [N_TAPS - 1 : 0]; //! Partial products (full precision)
    wire signed [NB_PROD             - 1 : 0] w_Prod_Trc  [N_TAPS - 1 : 0]; //! Truncated partial products
    reg  signed [NB_ADD              - 1 : 0] r_Sum                       ; //! Sum of partial products

    //! Shift Register
    integer ptr1, ptr2;
    always @(posedge i_Clk or posedge i_Rst)
    begin
        if (i_Rst == 1'b1)
        begin
            for(ptr1 = 1; ptr1 < N_TAPS; ptr1 = ptr1 + 1)
                r_Shift[ptr1] <= {NB_INPUT{1'b0}};
        end
        else
        begin
            if (i_Enable == 1'b1)
            begin
                for(ptr1 = 1; ptr1 < N_TAPS; ptr1 = ptr1 + 1)
                begin
                    if(ptr1==1)
                        r_Shift[ptr1] <= i_Data;
                    else
                        r_Shift[ptr1] <= r_Shift[ptr1 - 1];
                end
            end
        end
    end

    //! Products
    generate
        genvar ptr3;
        for(ptr3 = 0; ptr3 < N_TAPS; ptr3 = ptr3 + 1)
        begin
            if (ptr3 == 0)
                assign w_Prod_Full[ptr3] = i_Coeff[ptr3] * i_Data;
            else
                assign w_Prod_Full[ptr3] = i_Coeff[ptr3] * r_Shift[ptr3];
        end
    endgenerate

    //! Rounding/Truncation of the products
    `ifdef TRUNCATION
    generate
        genvar ptr4;
        for(ptr4 = 0; ptr4 < N_TAPS; ptr4 = ptr4 + 1)
            assign w_Prod_Trc[ptr4] = w_Prod_Full[ptr4][NB_INPUT + NB_COEFF - 1 -: NB_PROD];
    endgenerate
    `endif

    `ifdef ROUNDING
    wire signed [NB_INPUT + NB_COEFF : 0] w_Prod_Rnd [N_TAPS - 1 : 0]; //! Rounded partial products (additional bit for rounding)
    generate
        genvar ptr5;
        for(ptr5 = 0; ptr5 < N_TAPS; ptr5 = ptr5 + 1)
        begin
            assign w_Prod_Rnd[ptr5] = w_Prod_Full[ptr5] + {{(NB_PROD-1){1'b0}}, 1'b1, {(NB_INPUT + NB_COEFF - (NB_PROD-1) - 2){1'b0}}};
            assign w_Prod_Trc[ptr5] = w_Prod_Rnd[ptr5][NB_INPUT + NB_COEFF -: NB_PROD];
        end
    endgenerate
    `endif

    //! Adders
    integer ptr6;
    always @(*)
    begin
        r_Sum = {NB_ADD{1'b0}};
        for(ptr6 = 0; ptr6 < N_TAPS; ptr6 = ptr6 + 1)
            r_Sum = r_Sum + w_Prod_Trc[ptr6];
    end

    //! Output Assign and saturation of the output
    assign o_Data = ( ~|r_Sum[NB_ADD - 1 -: NB_SAT + 1] || &r_Sum[NB_ADD - 1 -: NB_SAT + 1])?
                        r_Sum[NB_ADD - (NBI_ADD - NBI_OUTPUT) - 1 -: NB_OUTPUT]:
                        r_Sum[NB_ADD - 1]?
                        {{1'b1}, {(NB_OUTPUT - 1){1'b0}}}:
                        {{1'b0}, {(NB_OUTPUT - 1){1'b1}}};
                        
endmodule