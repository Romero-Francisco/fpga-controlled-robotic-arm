-- Testbench that logs every edge of the servo outputs and btnU to
-- edges.txt; plot_waveforms.py turns the log into the figures in images/.
library ieee;
use ieee.std_logic_1164.all;
use std.textio.all;
entity tb_waveforms is end tb_waveforms;
architecture sim of tb_waveforms is
  signal clk : std_logic := '0';
  signal bu, bd, bc, cal : std_logic := '0';
  signal sw : std_logic_vector(1 downto 0) := "00";
  signal servo, an : std_logic_vector(3 downto 0);
  signal seg : std_logic_vector(6 downto 0);
  signal dp : std_logic;
  signal done : boolean := false;
begin
  clk <= not clk after 5 ns when not done;
  dut: entity work.brazo port map(clk, bu, bd, bc, sw, cal, servo, seg, dp, an);

  -- Stimulus: same timing as the Vivado capture in the report
  process begin
    wait for 25 ms;  bu <= '1';
    wait for 200 ms; bu <= '0';
    wait for 25 ms;  bu <= '1';
    wait for 190 ms; bu <= '0';
    wait for 30 ms;
    done <= true; wait;
  end process;

  -- Edge log: time (ns), signal, value -> edges.txt
  process
    file f : text open write_mode is "edges.txt";
    variable l : line;
    variable last_s : std_logic_vector(3 downto 0) := "0000";
    variable last_b : std_logic := '0';
  begin
    wait on servo, bu;
    for i in 0 to 3 loop
      if servo(i) /= last_s(i) then
        write(l, now / 1 ns); write(l, string'(" s")); write(l, i);
        write(l, string'(" ")); write(l, std_logic'image(servo(i)));
        writeline(f, l);
      end if;
    end loop;
    if bu /= last_b then
      write(l, now / 1 ns); write(l, string'(" btnU 0 "));
      write(l, std_logic'image(bu)); writeline(f, l);
    end if;
    last_s := servo; last_b := bu;
    if done then wait; end if;
  end process;
end sim;
