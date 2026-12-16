-- Testbench for brazo.vhd (VHDL-2008, GHDL)
-- Measures the PWM pulse width of the servo outputs after pressing the
-- buttons and reports the values; expected: 1500, 1600, 1450, 1500 us.
library ieee;
use ieee.std_logic_1164.all;
entity tb_brazo is end tb_brazo;
architecture sim of tb_brazo is
  signal clk : std_logic := '0';
  signal bu, bd, bc, cal : std_logic := '0';
  signal sw : std_logic_vector(1 downto 0) := "00";
  signal servo, an : std_logic_vector(3 downto 0);
  signal seg : std_logic_vector(6 downto 0);
  signal dp : std_logic;
  procedure width(signal s : std_logic; tag : string) is
    variable t0 : time;
  begin
    wait until rising_edge(s); t0 := now;
    wait until falling_edge(s);
    report tag & " pulse = " & time'image(now - t0);
  end procedure;
begin
  clk <= not clk after 5 ns;
  dut: entity work.brazo port map(clk, bu, bd, bc, sw, cal, servo, seg, dp, an);
  process begin
    width(servo(0), "reset servo1");
    wait until an = "1011"; wait for 1 ns; report "hundreds digit seg=" & to_string(seg);
    wait until an = "0111"; wait for 1 ns; report "servo digit seg=" & to_string(seg) & " dp=" & std_logic'image(dp);
    bu <= '1'; wait for 200 ms; bu <= '0';            -- about 10 steps up
    width(servo(0), "after btnU servo1");
    sw <= "11"; bd <= '1'; wait for 100 ms; bd <= '0'; -- about 5 steps down, gripper
    width(servo(3), "after btnD servo4");
    width(servo(1), "servo2 untouched");
    bc <= '1'; wait for 40 ms; bc <= '0';
    width(servo(0), "after btnC servo1");
    width(servo(3), "after btnC servo4");
    report "done"; std.env.stop;
  end process;
end sim;
