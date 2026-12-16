--------------------------------------------------------------------------
-- Proyecto final - Programacion 4 (FPGAs), UNAQ
-- Control de un brazo robotico EEZYbotArm MK1 de cuatro servos
-- Tarjeta: Digilent Basys 3 (Artix-7 XC7A35T), reloj de 100 MHz
-- Autores: Romero Manjarrez Francisco Rafael, Franco Garcia Leonardo
--
-- Funcionamiento:
--   sw(1:0)    selecciona el servo: 00 base, 01 hombro, 10 codo, 11 pinza
--   btnU/btnD  aumentan o disminuyen la posicion del servo seleccionado,
--              un paso cada 20 ms mientras se mantienen presionados
--   btnC       regresa los cuatro servos a la posicion de reposo (HOME)
--   cal (sw15) modo calibracion: ignora los limites MIN/MAX
--   Display    [servo] [centenas] [decenas] [unidades] de la posicion
--
-- Las posiciones se guardan en unidades de 10 us:
--   50 = 0.5 ms, 150 = 1.5 ms (centro), 250 = 2.5 ms
-- El ancho del pulso PWM de cada servo es pos(i) x 10 us, cada 20 ms.
--------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity brazo is
  port (clk              : in  std_logic;                     -- 100 MHz
        btnU, btnD, btnC : in  std_logic;                     -- botones
        sw               : in  std_logic_vector(1 downto 0);  -- servo
        cal              : in  std_logic;                     -- sw15
        servo            : out std_logic_vector(3 downto 0);  -- PWM, Pmod JB
        seg              : out std_logic_vector(6 downto 0);  -- segmentos
        dp               : out std_logic;                     -- punto
        an               : out std_logic_vector(3 downto 0)); -- anodos
end brazo;

architecture rtl of brazo is
  -- Arreglo con un valor por servo
  type arr is array (0 to 3) of integer range 0 to 255;

  -- Constantes de calibracion (unidades de 10 us)
  --                       base  hombro codo  pinza
  constant MIN  : arr := (  60,   60,   60,   60);  -- limite inferior
  constant MAX  : arr := ( 240,  240,  240,  240);  -- limite superior
  constant HOME : arr := ( 150,  150,  150,  150);  -- posicion de reposo
  constant ABS_MIN : integer := 50;    -- 0.5 ms, limite en modo calibracion
  constant ABS_MAX : integer := 250;   -- 2.5 ms, limite en modo calibracion

  signal pos   : arr := HOME;                        -- posicion de cada servo
  signal div   : integer range 0 to 999  := 0;       -- contador divisor
  signal frame : integer range 0 to 1999 := 0;       -- contador de periodo
  signal cnt   : unsigned(16 downto 0) := (others => '0'); -- barrido display
  signal b     : std_logic_vector(2 downto 0) := "000";    -- botones sinc.
  signal v, d  : integer range 0 to 255 := 0;        -- valor y digito
  signal dig   : std_logic_vector(1 downto 0);       -- digito activo
begin

  ------------------------------------------------------------------------
  -- Proceso sincrono: base de tiempo, movimiento y generacion de PWM
  ------------------------------------------------------------------------
  process(clk)
    variable s      : integer range 0 to 3;     -- servo seleccionado
    variable lo, hi : integer range 0 to 255;   -- limites vigentes
  begin
    if rising_edge(clk) then
      -- Registro de sincronizacion de las entradas asincronas (botones)
      b   <= btnU & btnD & btnC;

      -- Contador libre para el barrido del display
      cnt <= cnt + 1;

      -- Contador divisor: 1000 ciclos de 10 ns = un tick de 10 us
      if div = 999 then
        div <= 0;

        -- Contador de periodo: 2000 ticks de 10 us = 20 ms
        if frame = 1999 then
          frame <= 0;

          -- Una vez por periodo se actualiza la posicion (limitador de
          -- velocidad: un paso de 10 us cada 20 ms)
          s := to_integer(unsigned(sw));

          -- Multiplexor de limites: normales o de calibracion
          if cal = '1' then lo := ABS_MIN; hi := ABS_MAX;
          else              lo := MIN(s);  hi := MAX(s); end if;

          -- Sumador/restador con comparadores de limite
          if b(0) = '1' then                        -- btnC: reposo
            pos <= HOME;
          elsif b(2) = '1' and pos(s) < hi then     -- btnU: sumar
            pos(s) <= pos(s) + 1;
          elsif b(1) = '1' and pos(s) > lo then     -- btnD: restar
            pos(s) <= pos(s) - 1;
          end if;
        else
          frame <= frame + 1;
        end if;
      else
        div <= div + 1;
      end if;

      -- Comparadores PWM: la salida esta en alto mientras frame < pos(i).
      -- Las salidas son registradas para evitar glitches.
      for i in 0 to 3 loop
        if frame < pos(i) then servo(i) <= '1'; else servo(i) <= '0'; end if;
      end loop;
    end if;
  end process;

  ------------------------------------------------------------------------
  -- Display de 7 segmentos
  ------------------------------------------------------------------------
  -- Multiplexor: posicion del servo seleccionado
  v   <= pos(to_integer(unsigned(sw)));
  -- Los dos bits altos del contador eligen el digito (ciclo de 1.31 ms)
  dig <= std_logic_vector(cnt(16 downto 15));

  -- Conversion a decimal por comparaciones y restas sucesivas, y
  -- multiplexor de digitos con su anodo correspondiente
  process(v, dig, sw)
    variable r, h, t : integer range 0 to 255;  -- resto, centenas, decenas
  begin
    r := v; h := 0; t := 0;
    if r >= 200 then h := 2; r := r - 200;
    elsif r >= 100 then h := 1; r := r - 100; end if;
    for k in 1 to 9 loop
      if r >= 10 then r := r - 10; t := t + 1; end if;
    end loop;
    case dig is
      when "00"   => d <= r;  an <= "1110";                       -- unidades
      when "01"   => d <= t;  an <= "1101";                       -- decenas
      when "10"   => d <= h;  an <= "1011";                       -- centenas
      when others => d <= to_integer(unsigned(sw)) + 1; an <= "0111"; -- servo
    end case;
  end process;

  -- Punto decimal del digito izquierdo encendido en modo calibracion
  dp <= not cal when dig = "11" else '1';

  -- Decodificador BCD a 7 segmentos (gfedcba, activo en bajo)
  with d select seg <=
    "1000000" when 0, "1111001" when 1, "0100100" when 2,
    "0110000" when 3, "0011001" when 4, "0010010" when 5,
    "0000010" when 6, "1111000" when 7, "0000000" when 8,
    "0010000" when 9, "1111111" when others;
end rtl;
