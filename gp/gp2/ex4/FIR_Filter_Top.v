module FIR_Filter_Top
    #(
         parameter NB_INPUT      = 16, //! Total number of bits of the input sample value
         parameter NBF_INPUT     = 15, //! Number of bits of the fractional part of the input sample value
         parameter NB_OUTPUT     = 16, //! Total number of bits of the output sample value
         parameter NBF_OUTPUT    = 15, //! Number of bits of the fractional part of the output sample value
         parameter NB_COEFF      = 16, //! Total number of bits of the coefficient value
         parameter NBF_COEFF     = 15, //! Number of bits of the fractional part of the coefficient value
         parameter NB_PROD       = 17  //! Number of bits of the product at the output for rounding/truncation
     )
     (
         output signed [NB_OUTPUT - 1 : 0] o_Data,   //! Output sample
         input  signed [NB_INPUT  - 1 : 0] i_Data,   //! Input sample
         input                             i_Enable, //! Enable
         input                             i_Rst,    //! Reset
         input                             i_Clk     //! Clock
     );

    //! Local Parameters
    localparam N_TAPS =  4; //! Number of FIR filter coefficients

    //! Coefficients
    wire signed [NB_COEFF - 1 : 0] c_COEFF [N_TAPS- 1 : 0];

    assign c_COEFF[0] = 16'h0A3D; // 0.32031250
    assign c_COEFF[1] = 16'h0C4E; // 0.38671875
    assign c_COEFF[2] = 16'h0C4E; // 0.38671875
    assign c_COEFF[3] = 16'h0A3D; // 0.32031250

    //! FIR Filter Instance
    FIR_Filter
        #(
            .NB_INPUT   (NB_INPUT  ),
            .NBF_INPUT  (NBF_INPUT ),
            .NB_OUTPUT  (NB_OUTPUT ),
            .NBF_OUTPUT (NBF_OUTPUT),
            .NB_COEFF   (NB_COEFF  ),
            .NBF_COEFF  (NBF_COEFF ),
            .NB_PROD    (NB_PROD   ),
            .NB_TAPS    (N_TAPS    )
        ) u_Fir_Filter
        (
            .o_Data     (o_Data    ),
            .i_Data     (i_Data    ),
            .i_Coeff    (c_COEFF   ),
            .i_Enable   (i_Enable  ),
            .i_Rst      (i_Rst     ),
            .i_Clk      (i_Clk     )
        );

endmodule
