library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity ExponentialSearch_tb is
end ExponentialSearch_tb;

architecture behavioral of ExponentialSearch_tb is

    constant WIDTH : integer := 8;

    signal clk      : std_logic := '0';
    signal rst      : std_logic;
    signal data     : std_logic_vector(WIDTH - 1 downto 0) := (others => '0');
    signal data_av  : std_logic := '0';

    signal pos1, address1, data_in1, data_out1 : std_logic_vector(WIDTH - 1 downto 0);
    signal done1, sel_mem1, ld_mem1             : std_logic;

    signal pos2, address2, data_in2, data_out2 : std_logic_vector(WIDTH - 1 downto 0);
    signal done2, sel_mem2, ld_mem2             : std_logic;

begin

    ESTRUTURAL: entity work.ExponentialSearch(estrutural)
        generic map (WIDTH => WIDTH)
        port map (
            clk      => clk,
            rst      => rst,
            data     => data,
            data_av  => data_av,
            pos      => pos1,
            done     => done1,
            address  => address1,
            data_in  => data_in1,
            data_out => data_out1,
            sel_mem  => sel_mem1,
            ld_mem   => ld_mem1
        );

    RAM1: entity work.Memory
        generic map (DATA_WIDTH => WIDTH, ADDR_WIDTH => WIDTH, imageFileName => "image.txt")
        port map (
            clk      => clk,
            ce       => sel_mem1,
            wr       => ld_mem1,
            address  => address1,
            data_in  => data_out1,
            data_out => data_in1
        );

    COMPORTAMENTAL: entity work.ExponentialSearch(comportamental)
        generic map (WIDTH => WIDTH)
        port map (
            clk      => clk,
            rst      => rst,
            data     => data,
            data_av  => data_av,
            pos      => pos2,
            done     => done2,
            address  => address2,
            data_in  => data_in2,
            data_out => data_out2,
            sel_mem  => sel_mem2,
            ld_mem   => ld_mem2
        );

    RAM2: entity work.Memory
        generic map (DATA_WIDTH => WIDTH, ADDR_WIDTH => WIDTH, imageFileName => "image.txt")
        port map (
            clk      => clk,
            ce       => sel_mem2,
            wr       => ld_mem2,
            address  => address2,
            data_in  => data_out2,
            data_out => data_in2
        );

    clk <= not clk after 10 ns;
    rst <= '1', '0' after 25 ns;

    process(clk)
    begin
        if falling_edge(clk) and rst = '0' then
            assert done1 = done2 and pos1 = pos2 and address1 = address2 and sel_mem1 = sel_mem2
                report "Architectures diferentes!" severity error;
        end if;
    end process;

    process
        procedure busca(base, len, key : in integer) is
        begin
            wait until falling_edge(clk);
            data_av <= '1';
            data    <= std_logic_vector(to_unsigned(base, WIDTH));
            wait until falling_edge(clk);
            data    <= std_logic_vector(to_unsigned(len, WIDTH));
            wait until falling_edge(clk);
            data    <= std_logic_vector(to_unsigned(key, WIDTH));
            wait until falling_edge(clk);
            data_av <= '0';
            data    <= (others => '0');
            wait until done1 = '1' and done2 = '1';
            report "key=" & integer'image(key) &
                   "  estrutural pos=" & integer'image(to_integer(unsigned(pos1))) &
                   "  comportamental pos=" & integer'image(to_integer(unsigned(pos2)));
            wait until falling_edge(clk);
        end procedure;
    begin
        wait until rst = '0';
        busca(0, 10, 16#15#);
        busca(0, 10, 16#01#);
        busca(0, 10, 16#2A#);
        busca(0, 10, 16#16#);
        busca(0,  0, 16#05#);
        busca(2,  5, 16#10#);
        wait;
    end process;

end behavioral;
