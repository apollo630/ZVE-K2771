EESchema Schematic File Version 4
EELAYER 30 0
EELAYER END
$Descr A3 16535 11693
encoding utf-8
Sheet 1 1
Title "A7100 V30 IDE expansion"
Date "2023-11-26"
Rev "1.1"
Comp ""
Comment1 ""
Comment2 ""
Comment3 ""
Comment4 ""
$EndDescr
$Comp
L Timer:LM555xN U3
U 1 1 652FDB73
P 8650 1700
F 0 "U3" H 8950 2100 50  0000 C CNN
F 1 "NE555N" H 8650 1700 50  0000 C CNN
F 2 "Package_DIP:DIP-8_W7.62mm_LongPads" H 9300 1300 50  0001 C CNN
F 3 "http://www.ti.com/lit/ds/symlink/lm555.pdf" H 9500 1300 50  0001 C CNN
	1    8650 1700
	-1   0    0    -1  
$EndComp
$Comp
L 74xx:74LS245 U7
U 1 1 652FE297
P 12400 4600
F 0 "U7" H 12150 5300 50  0000 C CNN
F 1 "74HCT245" H 12650 3900 50  0000 C CNN
F 2 "Package_DIP:DIP-20_W7.62mm_Socket_LongPads" H 12400 4600 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS245" H 12400 4600 50  0001 C CNN
	1    12400 4600
	1    0    0    -1  
$EndComp
$Comp
L 74xx:74LS245 U6
U 1 1 652FED06
P 12400 2000
F 0 "U6" H 12150 2700 50  0000 C CNN
F 1 "74HCT245" H 12650 1300 50  0000 C CNN
F 2 "Package_DIP:DIP-20_W7.62mm_Socket_LongPads" H 12400 2000 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS245" H 12400 2000 50  0001 C CNN
	1    12400 2000
	1    0    0    -1  
$EndComp
$Comp
L Oscillator:GTXO-14V X2
U 1 1 65300836
P 6400 6800
F 0 "X2" H 6000 7100 50  0000 L CNN
F 1 "30 MHz" H 6650 6700 50  0000 L CNN
F 2 "Oscillator:Oscillator_DIP-14" H 6850 6450 50  0001 C CNN
F 3 "http://www.golledge.com/pdf/products/tcxos/gtxo14.pdf" H 6100 6900 50  0001 C CNN
	1    6400 6800
	1    0    0    -1  
$EndComp
$Comp
L Oscillator:GTXO-14V X1
U 1 1 65300CFB
P 6400 5800
F 0 "X1" H 6000 6100 50  0000 L CNN
F 1 "7.3728 MHz" H 6650 5700 50  0000 L CNN
F 2 "Oscillator:Oscillator_DIP-14" H 6850 5450 50  0001 C CNN
F 3 "http://www.golledge.com/pdf/products/tcxos/gtxo14.pdf" H 6100 5900 50  0001 C CNN
	1    6400 5800
	1    0    0    -1  
$EndComp
$Comp
L my_connectors:i8284_conn U1
U 1 1 6530155D
P 6350 9600
F 0 "U1" H 6800 10300 50  0000 C CNN
F 1 "i8284_conn" V 6350 9650 60  0000 C CNN
F 2 "my_footprints:i8284_conn" H 6300 9600 70  0001 C CNN
F 3 "DOCUMENTATION" H 6300 9600 70  0001 C CNN
	1    6350 9600
	-1   0    0    -1  
$EndComp
$Comp
L my_connectors:ide_conn CN2
U 1 1 653024C0
P 12650 7350
F 0 "CN2" H 12300 8600 70  0000 C CNN
F 1 "ide_conn" V 12650 7700 70  0000 C CNN
F 2 "my_footprints:v30ide_ide_edge_conn" H 12650 7350 70  0001 C CNN
F 3 "DOCUMENTATION" H 12650 7350 70  0001 C CNN
	1    12650 7350
	1    0    0    -1  
$EndComp
$Comp
L my_connectors:v30ide_ctrl_conn CN1
U 1 1 65303C7D
P 6000 4400
F 0 "CN1" H 6200 4900 70  0000 L CNN
F 1 "v30ide_ctrl_conn" V 6500 3800 70  0000 L CNN
F 2 "my_footprints:v30ide_ctrl_conn" H 6150 4150 60  0001 C CNN
F 3 "" H 6150 4150 60  0000 C CNN
	1    6000 4400
	-1   0    0    -1  
$EndComp
$Comp
L my_connectors:v30ide_bus_conn CN3
U 1 1 653058BE
P 15000 2500
F 0 "CN3" H 14700 4100 70  0000 L CNN
F 1 "v30ide_bus_conn" V 15150 2150 70  0000 L CNN
F 2 "my_footprints:v30ide_bus_conn" H 15150 2850 60  0001 C CNN
F 3 "" H 15150 2850 60  0000 C CNN
	1    15000 2500
	1    0    0    -1  
$EndComp
$Comp
L my_parts:D71011C U2
U 1 1 653075DC
P 8500 9600
F 0 "U2" H 8050 10300 50  0000 C CNN
F 1 "D71011C-10" V 8500 9700 50  0000 C CNN
F 2 "Package_DIP:DIP-18_W7.62mm_LongPads" H 8450 9600 70  0001 C CNN
F 3 "DOCUMENTATION" H 8450 9600 70  0001 C CNN
	1    8500 9600
	1    0    0    -1  
$EndComp
Wire Wire Line
	7150 9150 7700 9150
Wire Wire Line
	7150 9250 7700 9250
Wire Wire Line
	7150 9350 7700 9350
Wire Wire Line
	7150 9450 7700 9450
Wire Wire Line
	7150 9650 7700 9650
Wire Wire Line
	7150 9750 7700 9750
Wire Wire Line
	7150 9850 7700 9850
$Comp
L power:GND #PWR014
U 1 1 6530F53A
P 7450 9950
F 0 "#PWR014" H 7450 9700 50  0001 C CNN
F 1 "GND" H 7455 9777 50  0000 C CNN
F 2 "" H 7450 9950 50  0001 C CNN
F 3 "" H 7450 9950 50  0001 C CNN
	1    7450 9950
	1    0    0    -1  
$EndComp
Wire Wire Line
	7150 9950 7450 9950
Connection ~ 7450 9950
Wire Wire Line
	7450 9950 7700 9950
NoConn ~ 5550 9650
NoConn ~ 5550 9550
NoConn ~ 5550 9350
NoConn ~ 5550 9250
$Comp
L power:+5V #PWR06
U 1 1 65312C82
P 5550 9050
F 0 "#PWR06" H 5550 8900 50  0001 C CNN
F 1 "+5V" V 5565 9178 50  0000 L CNN
F 2 "" H 5550 9050 50  0001 C CNN
F 3 "" H 5550 9050 50  0001 C CNN
	1    5550 9050
	1    0    0    -1  
$EndComp
NoConn ~ 9300 9250
NoConn ~ 9300 9350
$Comp
L power:+5V #PWR023
U 1 1 65313F8C
P 9400 9150
F 0 "#PWR023" H 9400 9000 50  0001 C CNN
F 1 "+5V" V 9415 9278 50  0000 L CNN
F 2 "" H 9400 9150 50  0001 C CNN
F 3 "" H 9400 9150 50  0001 C CNN
	1    9400 9150
	0    1    1    0   
$EndComp
$Comp
L power:+5V #PWR024
U 1 1 653146B5
P 9400 9450
F 0 "#PWR024" H 9400 9300 50  0001 C CNN
F 1 "+5V" V 9415 9578 50  0000 L CNN
F 2 "" H 9400 9450 50  0001 C CNN
F 3 "" H 9400 9450 50  0001 C CNN
	1    9400 9450
	0    1    1    0   
$EndComp
$Comp
L power:+5V #PWR025
U 1 1 65314EFD
P 9400 9650
F 0 "#PWR025" H 9400 9500 50  0001 C CNN
F 1 "+5V" V 9415 9778 50  0000 L CNN
F 2 "" H 9400 9650 50  0001 C CNN
F 3 "" H 9400 9650 50  0001 C CNN
	1    9400 9650
	0    1    1    0   
$EndComp
Wire Wire Line
	9300 9150 9400 9150
Wire Wire Line
	9300 9450 9400 9450
Wire Wire Line
	9300 9650 9400 9650
Text Label 7300 9150 0    50   ~ 0
CSYNC
Text Label 7300 9250 0    50   ~ 0
PCLK
Text Label 7300 9350 0    50   ~ 0
~AEN1
Text Label 7300 9450 0    50   ~ 0
RDY1
Text Label 7300 9650 0    50   ~ 0
RDY2
Text Label 7300 9750 0    50   ~ 0
~AEN2
Text Label 7300 9850 0    50   ~ 0
CLK
Text Label 8200 3700 2    50   ~ 0
AB1
Text Label 8200 3800 2    50   ~ 0
AB2
Text Label 8200 3900 2    50   ~ 0
AB3
Wire Wire Line
	8200 4000 7950 4000
Wire Wire Line
	8200 4100 7950 4100
Wire Wire Line
	8200 4200 7950 4200
Wire Wire Line
	8200 4300 7950 4300
Text Label 8200 4000 2    50   ~ 0
ABC
Text Label 8200 4100 2    50   ~ 0
ABD
Text Label 8200 4200 2    50   ~ 0
ABE
Text Label 8200 4300 2    50   ~ 0
ABF
Text Label 8200 4500 2    50   ~ 0
~AIOWC
Text Label 9200 4400 0    50   ~ 0
~LBADROUT
Text Label 9200 4200 0    50   ~ 0
DA0
Text Label 9200 4100 0    50   ~ 0
DA1
Text Label 9200 4000 0    50   ~ 0
DA2
Text Label 9200 3900 0    50   ~ 0
~DIOR
Text Label 9200 3800 0    50   ~ 0
~DIOW
$Comp
L power:+5V #PWR019
U 1 1 65326DD5
P 8000 6500
F 0 "#PWR019" H 8000 6350 50  0001 C CNN
F 1 "+5V" V 8100 6550 50  0000 C CNN
F 2 "" H 8000 6500 50  0001 C CNN
F 3 "" H 8000 6500 50  0001 C CNN
	1    8000 6500
	0    -1   -1   0   
$EndComp
Wire Wire Line
	8000 6500 8100 6500
Text Label 8100 6800 2    50   ~ 0
CLKFAST
Text Label 8100 6900 2    50   ~ 0
~IDEVALID
Text Label 8100 7000 2    50   ~ 0
AB4
Text Label 8100 7100 2    50   ~ 0
AB5
Text Label 8100 7200 2    50   ~ 0
RESET
Text Label 7600 8050 3    50   ~ 0
READYIN
NoConn ~ 8100 7400
NoConn ~ 8100 7500
$Comp
L power:GND #PWR021
U 1 1 65332BC3
P 9400 7500
F 0 "#PWR021" H 9400 7250 50  0001 C CNN
F 1 "GND" V 9300 7500 50  0000 C CNN
F 2 "" H 9400 7500 50  0001 C CNN
F 3 "" H 9400 7500 50  0001 C CNN
	1    9400 7500
	0    -1   -1   0   
$EndComp
Text Label 9300 7400 0    50   ~ 0
SLOWFF1
Text Label 9300 7300 0    50   ~ 0
SLOWFF2
Wire Wire Line
	9300 7400 9700 7400
Wire Wire Line
	9300 7300 9700 7300
Text Label 9300 7200 0    50   ~ 0
FASTFF1
Text Label 9300 7100 0    50   ~ 0
FASTFF2
Text Label 9300 7000 0    50   ~ 0
CLKOUT
Text Label 9300 6800 0    50   ~ 0
~CS1FX
Text Label 9300 6900 0    50   ~ 0
~CS3FX
Text Label 9300 6700 0    50   ~ 0
~IDERESET
Text Label 9300 6600 0    50   ~ 0
READYOUT
NoConn ~ 9300 6500
Wire Wire Line
	9300 7200 9700 7200
Wire Wire Line
	9300 7100 9700 7100
NoConn ~ 9700 7400
NoConn ~ 9700 7200
NoConn ~ 9700 7100
$Comp
L Device:R R4
U 1 1 6538B3AB
P 10150 9200
F 0 "R4" H 10220 9246 50  0000 L CNN
F 1 "22" H 10220 9155 50  0000 L CNN
F 2 "Resistor_THT:R_Axial_DIN0207_L6.3mm_D2.5mm_P10.16mm_Horizontal" V 10080 9200 50  0001 C CNN
F 3 "~" H 10150 9200 50  0001 C CNN
	1    10150 9200
	1    0    0    -1  
$EndComp
Wire Wire Line
	10150 9550 9300 9550
Text Label 9750 9550 0    50   ~ 0
EXTCLKIN
Wire Wire Line
	5550 9950 5400 9950
Wire Wire Line
	5400 9950 5400 10350
Wire Wire Line
	9450 10350 9450 9950
Wire Wire Line
	9450 9950 9300 9950
Text Label 7300 10350 0    50   ~ 0
RESET
Wire Wire Line
	5550 9850 5300 9850
Wire Wire Line
	5300 9850 5300 10450
Wire Wire Line
	5300 10450 9550 10450
Wire Wire Line
	9550 10450 9550 9850
Wire Wire Line
	9550 9850 9300 9850
Text Label 7300 10450 0    50   ~ 0
~RESIN
Wire Wire Line
	5550 9750 5200 9750
Wire Wire Line
	5200 9750 5200 10550
Wire Wire Line
	5200 10550 9650 10550
Wire Wire Line
	9650 10550 9650 9750
Wire Wire Line
	9650 9750 9300 9750
Text Label 7300 10550 0    50   ~ 0
OSC
Wire Wire Line
	5400 10350 9450 10350
Wire Wire Line
	7150 9550 7250 9550
Wire Wire Line
	7700 9550 7600 9550
Text Label 7250 8350 1    50   ~ 0
READYOUT
Connection ~ 5400 9950
Wire Wire Line
	5550 9050 5550 9150
Wire Wire Line
	6700 5800 7450 5800
NoConn ~ 5900 6800
NoConn ~ 5900 5800
$Comp
L power:GND #PWR07
U 1 1 653C4A31
P 6300 6100
F 0 "#PWR07" H 6300 5850 50  0001 C CNN
F 1 "GND" V 6305 5972 50  0000 R CNN
F 2 "" H 6300 6100 50  0001 C CNN
F 3 "" H 6300 6100 50  0001 C CNN
	1    6300 6100
	0    1    1    0   
$EndComp
$Comp
L power:GND #PWR08
U 1 1 653C6733
P 6300 7100
F 0 "#PWR08" H 6300 6850 50  0001 C CNN
F 1 "GND" V 6305 6972 50  0000 R CNN
F 2 "" H 6300 7100 50  0001 C CNN
F 3 "" H 6300 7100 50  0001 C CNN
	1    6300 7100
	0    1    1    0   
$EndComp
$Comp
L power:+5V #PWR09
U 1 1 653C9063
P 6400 5400
F 0 "#PWR09" H 6400 5250 50  0001 C CNN
F 1 "+5V" H 6415 5573 50  0000 C CNN
F 2 "" H 6400 5400 50  0001 C CNN
F 3 "" H 6400 5400 50  0001 C CNN
	1    6400 5400
	1    0    0    -1  
$EndComp
$Comp
L power:+5V #PWR010
U 1 1 653C9E83
P 6400 6400
F 0 "#PWR010" H 6400 6250 50  0001 C CNN
F 1 "+5V" H 6415 6573 50  0000 C CNN
F 2 "" H 6400 6400 50  0001 C CNN
F 3 "" H 6400 6400 50  0001 C CNN
	1    6400 6400
	1    0    0    -1  
$EndComp
Wire Wire Line
	6400 5400 6400 5500
Wire Wire Line
	6300 6100 6400 6100
Wire Wire Line
	6400 6400 6400 6500
Wire Wire Line
	6300 7100 6400 7100
Wire Wire Line
	10150 9350 10150 9550
$Comp
L Device:R R3
U 1 1 653D8759
P 9850 7300
F 0 "R3" V 9643 7300 50  0000 C CNN
F 1 "1.5k" V 9734 7300 50  0000 C CNN
F 2 "Resistor_THT:R_Axial_DIN0207_L6.3mm_D2.5mm_P10.16mm_Horizontal" V 9780 7300 50  0001 C CNN
F 3 "~" H 9850 7300 50  0001 C CNN
	1    9850 7300
	0    1    1    0   
$EndComp
Text Label 6600 4500 0    50   ~ 0
~AIOWC
Text Label 8200 4400 2    50   ~ 0
~IORC
Text Label 8200 4600 2    50   ~ 0
~LBADDRIN
Text Label 8550 5700 0    50   ~ 0
SELCLK
Text Label 8100 6700 2    50   ~ 0
CLKSLOW
Text Label 8550 6200 0    50   ~ 0
READYOUT
Text Label 6600 4400 0    50   ~ 0
~IORC
Text Label 10150 8800 1    50   ~ 0
CLKOUT
$Comp
L Device:CP C18
U 1 1 65390557
P 8100 2150
F 0 "C18" H 8218 2196 50  0000 L CNN
F 1 "0.68uF" H 8218 2105 50  0000 L CNN
F 2 "Capacitor_THT:CP_Radial_Tantal_D4.5mm_P2.50mm" H 8138 2000 50  0001 C CNN
F 3 "~" H 8100 2150 50  0001 C CNN
	1    8100 2150
	1    0    0    -1  
$EndComp
$Comp
L Device:C C19
U 1 1 65390F3E
P 9400 1700
F 0 "C19" V 9148 1700 50  0000 C CNN
F 1 "47nF" V 9239 1700 50  0000 C CNN
F 2 "Capacitor_THT:C_Disc_D5.0mm_W2.5mm_P5.00mm" H 9438 1550 50  0001 C CNN
F 3 "~" H 9400 1700 50  0001 C CNN
	1    9400 1700
	0    1    1    0   
$EndComp
$Comp
L Device:R R2
U 1 1 653923A9
P 7900 1700
F 0 "R2" V 8000 1700 50  0000 C CNN
F 1 "15k" V 7900 1700 50  0000 C CNN
F 2 "Resistor_THT:R_Axial_DIN0207_L6.3mm_D2.5mm_P10.16mm_Horizontal" V 7830 1700 50  0001 C CNN
F 3 "~" H 7900 1700 50  0001 C CNN
	1    7900 1700
	0    1    1    0   
$EndComp
$Comp
L Device:R R1
U 1 1 653931F2
P 7900 1500
F 0 "R1" V 7800 1500 50  0000 C CNN
F 1 "100" V 7900 1500 50  0000 C CNN
F 2 "Resistor_THT:R_Axial_DIN0207_L6.3mm_D2.5mm_P10.16mm_Horizontal" V 7830 1500 50  0001 C CNN
F 3 "~" H 7900 1500 50  0001 C CNN
	1    7900 1500
	0    1    1    0   
$EndComp
$Comp
L power:+5V #PWR022
U 1 1 65394C74
P 9250 1900
F 0 "#PWR022" H 9250 1750 50  0001 C CNN
F 1 "+5V" H 9265 2073 50  0000 C CNN
F 2 "" H 9250 1900 50  0001 C CNN
F 3 "" H 9250 1900 50  0001 C CNN
	1    9250 1900
	0    1    1    0   
$EndComp
Wire Wire Line
	9150 1900 9250 1900
$Comp
L power:GND #PWR026
U 1 1 653995CC
P 9650 1700
F 0 "#PWR026" H 9650 1450 50  0001 C CNN
F 1 "GND" V 9655 1572 50  0000 R CNN
F 2 "" H 9650 1700 50  0001 C CNN
F 3 "" H 9650 1700 50  0001 C CNN
	1    9650 1700
	0    -1   -1   0   
$EndComp
Wire Wire Line
	9150 1700 9250 1700
Wire Wire Line
	9550 1700 9650 1700
$Comp
L power:+5V #PWR017
U 1 1 653A0CBD
P 8650 1200
F 0 "#PWR017" H 8650 1050 50  0001 C CNN
F 1 "+5V" H 8665 1373 50  0000 C CNN
F 2 "" H 8650 1200 50  0001 C CNN
F 3 "" H 8650 1200 50  0001 C CNN
	1    8650 1200
	1    0    0    -1  
$EndComp
$Comp
L power:GND #PWR018
U 1 1 653A163E
P 8650 2400
F 0 "#PWR018" H 8650 2150 50  0001 C CNN
F 1 "GND" V 8655 2272 50  0000 R CNN
F 2 "" H 8650 2400 50  0001 C CNN
F 3 "" H 8650 2400 50  0001 C CNN
	1    8650 2400
	1    0    0    -1  
$EndComp
Wire Wire Line
	8650 1300 8650 1200
Wire Wire Line
	8150 1500 8050 1500
Wire Wire Line
	8150 1700 8100 1700
Wire Wire Line
	8100 1700 8100 1900
Wire Wire Line
	8100 1900 8150 1900
Connection ~ 8100 1700
Wire Wire Line
	8100 1700 8050 1700
Wire Wire Line
	8100 1900 8100 2000
Connection ~ 8100 1900
Wire Wire Line
	8100 2300 8100 2350
Wire Wire Line
	8100 2350 8650 2350
Wire Wire Line
	8650 2100 8650 2350
Connection ~ 8650 2350
Wire Wire Line
	8650 2350 8650 2400
$Comp
L power:+5V #PWR015
U 1 1 653E90EF
P 7650 1700
F 0 "#PWR015" H 7650 1550 50  0001 C CNN
F 1 "+5V" H 7665 1873 50  0000 C CNN
F 2 "" H 7650 1700 50  0001 C CNN
F 3 "" H 7650 1700 50  0001 C CNN
	1    7650 1700
	0    -1   -1   0   
$EndComp
Wire Wire Line
	7650 1700 7750 1700
Wire Wire Line
	7750 1500 6950 1500
Text Label 6950 2250 1    50   ~ 0
IDE_LED
Wire Wire Line
	6950 1500 6950 4100
Wire Wire Line
	10000 1500 9150 1500
Wire Wire Line
	14400 1500 14150 1500
Text Label 14350 1500 2    50   ~ 0
DB0
Wire Wire Line
	14400 3000 14150 3000
Wire Wire Line
	14400 2900 14150 2900
Wire Wire Line
	14400 2800 14150 2800
Wire Wire Line
	14400 2700 14150 2700
Wire Wire Line
	14400 2600 14150 2600
Wire Wire Line
	14400 2500 14150 2500
Wire Wire Line
	14400 2400 14150 2400
Wire Wire Line
	14400 2300 14150 2300
Wire Wire Line
	14400 2200 14150 2200
Wire Wire Line
	14400 2100 14150 2100
Wire Wire Line
	14400 2000 14150 2000
Wire Wire Line
	14400 1900 14150 1900
Wire Wire Line
	14400 1800 14150 1800
Wire Wire Line
	14400 1700 14150 1700
Wire Wire Line
	14400 1600 14150 1600
Text Label 14400 3000 2    50   ~ 0
DB15
Text Label 14350 1600 2    50   ~ 0
DB1
Text Label 14350 1700 2    50   ~ 0
DB2
Text Label 14350 1800 2    50   ~ 0
DB3
Text Label 14350 1900 2    50   ~ 0
DB4
Text Label 14350 2000 2    50   ~ 0
DB5
Text Label 14350 2100 2    50   ~ 0
DB6
Text Label 14350 2300 2    50   ~ 0
DB8
Text Label 14350 2400 2    50   ~ 0
DB9
Text Label 14400 2500 2    50   ~ 0
DB10
Text Label 14400 2600 2    50   ~ 0
DB11
Text Label 14400 2700 2    50   ~ 0
DB12
Text Label 14400 2800 2    50   ~ 0
DB13
Text Label 14400 2900 2    50   ~ 0
DB14
Text Label 14350 2200 2    50   ~ 0
DB7
Wire Wire Line
	14400 3200 14150 3200
Wire Wire Line
	14400 3300 14150 3300
Wire Wire Line
	14400 3400 14150 3400
Wire Wire Line
	14400 3500 14150 3500
Wire Wire Line
	14400 3700 14150 3700
Wire Wire Line
	14400 3800 14150 3800
Wire Wire Line
	14400 3900 14150 3900
Wire Wire Line
	14400 4000 14150 4000
Wire Wire Line
	14400 4100 14150 4100
Text Label 14350 3200 2    50   ~ 0
ABC
Text Label 14350 3300 2    50   ~ 0
ABD
Text Label 14350 3400 2    50   ~ 0
ABE
Text Label 14350 3500 2    50   ~ 0
ABF
Text Label 14350 3700 2    50   ~ 0
AB1
Text Label 14350 3800 2    50   ~ 0
AB2
Text Label 14350 3900 2    50   ~ 0
AB3
Text Label 14350 4000 2    50   ~ 0
AB4
Text Label 14350 4100 2    50   ~ 0
AB5
Wire Wire Line
	12900 1500 13100 1500
Wire Wire Line
	12900 1600 13100 1600
Wire Wire Line
	12900 1700 13100 1700
Wire Wire Line
	12900 1800 13100 1800
Wire Wire Line
	12900 1900 13100 1900
Wire Wire Line
	12900 2000 13100 2000
Wire Wire Line
	12900 2100 13100 2100
Wire Wire Line
	12900 2200 13100 2200
Text Label 12900 2200 0    50   ~ 0
DB0
Text Label 12900 2100 0    50   ~ 0
DB1
Text Label 12900 2000 0    50   ~ 0
DB2
Text Label 12900 1900 0    50   ~ 0
DB3
Text Label 12900 1800 0    50   ~ 0
DB4
Text Label 12900 1700 0    50   ~ 0
DB5
Text Label 12900 1600 0    50   ~ 0
DB6
Text Label 12900 1500 0    50   ~ 0
DB7
Text Label 12900 4100 0    50   ~ 0
DB8
Wire Wire Line
	12900 4100 13100 4100
Wire Wire Line
	12900 4200 13100 4200
Wire Wire Line
	12900 4300 13100 4300
Wire Wire Line
	12900 4400 13100 4400
Wire Wire Line
	12900 4500 13100 4500
Wire Wire Line
	12900 4600 13100 4600
Wire Wire Line
	12900 4700 13100 4700
Wire Wire Line
	12900 4800 13100 4800
Text Label 12900 4200 0    50   ~ 0
DB9
Text Label 12900 4300 0    50   ~ 0
DB10
Text Label 12900 4400 0    50   ~ 0
DB11
Text Label 12900 4500 0    50   ~ 0
DB12
Text Label 12900 4600 0    50   ~ 0
DB13
Text Label 12900 4700 0    50   ~ 0
DB14
Text Label 12900 4800 0    50   ~ 0
DB15
Entry Wire Line
	13100 4200 13200 4100
Entry Wire Line
	13100 4100 13200 4000
Entry Wire Line
	13100 4300 13200 4200
Entry Wire Line
	13100 4400 13200 4300
Entry Wire Line
	13100 4500 13200 4400
Entry Wire Line
	13100 4600 13200 4500
Entry Wire Line
	13100 4700 13200 4600
Entry Wire Line
	13100 4800 13200 4700
Entry Wire Line
	13100 2200 13200 2100
Entry Wire Line
	13100 2100 13200 2000
Entry Wire Line
	13100 2000 13200 1900
Entry Wire Line
	13100 1900 13200 1800
Entry Wire Line
	13100 1800 13200 1700
Entry Wire Line
	13100 1700 13200 1600
Entry Wire Line
	13100 1600 13200 1500
Entry Wire Line
	13100 1500 13200 1400
Entry Wire Line
	14050 1400 14150 1500
Entry Wire Line
	14050 1500 14150 1600
Entry Wire Line
	14050 1600 14150 1700
Entry Wire Line
	14050 1700 14150 1800
Entry Wire Line
	14050 1800 14150 1900
Entry Wire Line
	14050 1900 14150 2000
Entry Wire Line
	14050 2000 14150 2100
Entry Wire Line
	14050 2100 14150 2200
Entry Wire Line
	14050 2200 14150 2300
Entry Wire Line
	14050 2300 14150 2400
Entry Wire Line
	14050 2400 14150 2500
Entry Wire Line
	14050 2500 14150 2600
Entry Wire Line
	14050 2600 14150 2700
Entry Wire Line
	14050 2700 14150 2800
Entry Wire Line
	14050 2800 14150 2900
Entry Wire Line
	14050 2900 14150 3000
Wire Wire Line
	11900 1500 11700 1500
Wire Wire Line
	11900 1600 11700 1600
Wire Wire Line
	11900 1700 11700 1700
Wire Wire Line
	11900 1800 11700 1800
Wire Wire Line
	11900 1900 11700 1900
Wire Wire Line
	11900 2000 11700 2000
Wire Wire Line
	11900 2100 11700 2100
Wire Wire Line
	11900 2200 11700 2200
Text Label 11850 2200 2    50   ~ 0
DD0
Text Label 11850 2100 2    50   ~ 0
DD1
Text Label 11850 2000 2    50   ~ 0
DD2
Text Label 11850 1900 2    50   ~ 0
DD3
Text Label 11850 1800 2    50   ~ 0
DD4
Text Label 11850 1700 2    50   ~ 0
DD5
Text Label 11850 1600 2    50   ~ 0
DD6
Text Label 11850 1500 2    50   ~ 0
DD7
Wire Wire Line
	11900 4100 11700 4100
Wire Wire Line
	11900 4200 11700 4200
Wire Wire Line
	11900 4300 11700 4300
Wire Wire Line
	11900 4400 11700 4400
Wire Wire Line
	11900 4500 11700 4500
Wire Wire Line
	11900 4600 11700 4600
Wire Wire Line
	11900 4700 11700 4700
Wire Wire Line
	11900 4800 11700 4800
Text Label 11850 4100 2    50   ~ 0
DD8
Text Label 11850 4200 2    50   ~ 0
DD9
Text Label 11900 4300 2    50   ~ 0
DD10
Text Label 11900 4400 2    50   ~ 0
DD11
Text Label 11900 4500 2    50   ~ 0
DD12
Text Label 11900 4600 2    50   ~ 0
DD13
Text Label 11900 4700 2    50   ~ 0
DD14
Text Label 11900 4800 2    50   ~ 0
DD15
Entry Wire Line
	11600 1600 11700 1500
Entry Wire Line
	11600 1700 11700 1600
Entry Wire Line
	11600 1800 11700 1700
Entry Wire Line
	11600 1900 11700 1800
Entry Wire Line
	11600 2000 11700 1900
Entry Wire Line
	11600 2100 11700 2000
Entry Wire Line
	11600 2200 11700 2100
Entry Wire Line
	11600 2300 11700 2200
Entry Wire Line
	11600 4900 11700 4800
Entry Wire Line
	11600 4800 11700 4700
Entry Wire Line
	11600 4700 11700 4600
Entry Wire Line
	11600 4600 11700 4500
Entry Wire Line
	11600 4500 11700 4400
Entry Wire Line
	11600 4400 11700 4300
Entry Wire Line
	11600 4300 11700 4200
Entry Wire Line
	11600 4200 11700 4100
Wire Wire Line
	13600 6500 13400 6500
Wire Wire Line
	13600 6600 13400 6600
Wire Wire Line
	13600 6700 13400 6700
Wire Wire Line
	13600 6800 13400 6800
Wire Wire Line
	13600 6900 13400 6900
Wire Wire Line
	13600 7000 13400 7000
Wire Wire Line
	13600 7100 13400 7100
Wire Wire Line
	13600 7200 13400 7200
Text Label 13550 6500 2    50   ~ 0
DD8
Text Label 13550 6600 2    50   ~ 0
DD9
Text Label 13600 6700 2    50   ~ 0
DD10
Text Label 13600 6800 2    50   ~ 0
DD11
Text Label 13600 6900 2    50   ~ 0
DD12
Text Label 13600 7000 2    50   ~ 0
DD13
Text Label 13600 7100 2    50   ~ 0
DD14
Text Label 13600 7200 2    50   ~ 0
DD15
Wire Wire Line
	11900 6500 11700 6500
Wire Wire Line
	11900 6600 11700 6600
Wire Wire Line
	11900 6700 11700 6700
Wire Wire Line
	11900 6800 11700 6800
Wire Wire Line
	11900 6900 11700 6900
Wire Wire Line
	11900 7000 11700 7000
Wire Wire Line
	11900 7100 11700 7100
Wire Wire Line
	11900 7200 11700 7200
Text Label 11850 7200 2    50   ~ 0
DD0
Text Label 11850 7100 2    50   ~ 0
DD1
Text Label 11850 7000 2    50   ~ 0
DD2
Text Label 11850 6900 2    50   ~ 0
DD3
Text Label 11850 6800 2    50   ~ 0
DD4
Text Label 11850 6700 2    50   ~ 0
DD5
Text Label 11850 6600 2    50   ~ 0
DD6
Text Label 11850 6500 2    50   ~ 0
DD7
Entry Wire Line
	13600 6500 13700 6400
Entry Wire Line
	13600 6600 13700 6500
Entry Wire Line
	13600 6700 13700 6600
Entry Wire Line
	13600 6800 13700 6700
Entry Wire Line
	13600 6900 13700 6800
Entry Wire Line
	13600 7000 13700 6900
Entry Wire Line
	13600 7100 13700 7000
Entry Wire Line
	13600 7200 13700 7100
Entry Wire Line
	11600 7100 11700 7200
Entry Wire Line
	11600 7000 11700 7100
Entry Wire Line
	11600 6900 11700 7000
Entry Wire Line
	11600 6800 11700 6900
Entry Wire Line
	11600 6700 11700 6800
Entry Wire Line
	11600 6600 11700 6700
Entry Wire Line
	11600 6500 11700 6600
Entry Wire Line
	11600 6400 11700 6500
Entry Wire Line
	7850 4200 7950 4300
Entry Wire Line
	7850 4100 7950 4200
Entry Wire Line
	7850 4000 7950 4100
Entry Wire Line
	7850 3900 7950 4000
Entry Wire Line
	9250 8700 9350 8800
Entry Wire Line
	9250 8600 9350 8700
Wire Wire Line
	11900 6300 11900 6400
Wire Wire Line
	13750 8600 13750 8200
Wire Wire Line
	13750 8200 13400 8200
Wire Wire Line
	13850 8700 13850 8100
Wire Wire Line
	13850 8100 13400 8100
Entry Wire Line
	14050 3300 14150 3200
Entry Wire Line
	14050 3300 14150 3200
Entry Wire Line
	14050 3400 14150 3300
Entry Wire Line
	14050 3500 14150 3400
Entry Wire Line
	14050 3600 14150 3500
Entry Wire Line
	14050 3800 14150 3700
Entry Wire Line
	14050 3900 14150 3800
Entry Wire Line
	14050 4000 14150 3900
Entry Wire Line
	14050 4100 14150 4000
Entry Wire Line
	14050 4200 14150 4100
Wire Bus Line
	14050 8900 9350 8900
Text Label 11700 6300 0    50   ~ 0
~IDERESET
Text Label 11600 7500 0    50   ~ 0
~DIOW
Text Label 11600 7600 0    50   ~ 0
~DIOR
Text Label 13450 8100 0    50   ~ 0
DA2
Text Label 11600 8000 0    50   ~ 0
DA1
Text Label 11600 8100 0    50   ~ 0
DA0
Text Label 11600 8200 0    50   ~ 0
~CS1FX
Text Label 13450 8200 0    50   ~ 0
~CS3FX
Wire Wire Line
	11200 7500 11900 7500
Wire Wire Line
	11100 7600 11900 7600
Wire Wire Line
	10700 8200 11900 8200
Wire Wire Line
	10600 8600 13750 8600
Wire Wire Line
	11000 8700 13850 8700
Wire Wire Line
	10800 8100 11900 8100
Wire Wire Line
	10900 8000 11900 8000
$Comp
L power:GND #PWR027
U 1 1 659BA784
P 11800 7300
F 0 "#PWR027" H 11800 7050 50  0001 C CNN
F 1 "GND" V 11805 7172 50  0000 R CNN
F 2 "" H 11800 7300 50  0001 C CNN
F 3 "" H 11800 7300 50  0001 C CNN
	1    11800 7300
	0    1    1    0   
$EndComp
Wire Wire Line
	11900 7300 11800 7300
NoConn ~ 11900 7400
NoConn ~ 11900 7700
NoConn ~ 11900 7800
NoConn ~ 11900 7900
NoConn ~ 11900 8300
NoConn ~ 13400 7700
NoConn ~ 13400 7300
NoConn ~ 13400 7900
NoConn ~ 13400 8000
$Comp
L power:GND #PWR032
U 1 1 65A5A65A
P 13500 7400
F 0 "#PWR032" H 13500 7150 50  0001 C CNN
F 1 "GND" V 13505 7272 50  0000 R CNN
F 2 "" H 13500 7400 50  0001 C CNN
F 3 "" H 13500 7400 50  0001 C CNN
	1    13500 7400
	0    -1   -1   0   
$EndComp
$Comp
L power:GND #PWR033
U 1 1 65A5B395
P 13500 7500
F 0 "#PWR033" H 13500 7250 50  0001 C CNN
F 1 "GND" V 13505 7372 50  0000 R CNN
F 2 "" H 13500 7500 50  0001 C CNN
F 3 "" H 13500 7500 50  0001 C CNN
	1    13500 7500
	0    -1   -1   0   
$EndComp
$Comp
L power:GND #PWR034
U 1 1 65A5B6B9
P 13500 7600
F 0 "#PWR034" H 13500 7350 50  0001 C CNN
F 1 "GND" V 13505 7472 50  0000 R CNN
F 2 "" H 13500 7600 50  0001 C CNN
F 3 "" H 13500 7600 50  0001 C CNN
	1    13500 7600
	0    -1   -1   0   
$EndComp
$Comp
L power:GND #PWR035
U 1 1 65A5B928
P 13500 7800
F 0 "#PWR035" H 13500 7550 50  0001 C CNN
F 1 "GND" V 13505 7672 50  0000 R CNN
F 2 "" H 13500 7800 50  0001 C CNN
F 3 "" H 13500 7800 50  0001 C CNN
	1    13500 7800
	0    -1   -1   0   
$EndComp
$Comp
L power:GND #PWR036
U 1 1 65A5BBE7
P 13500 8300
F 0 "#PWR036" H 13500 8050 50  0001 C CNN
F 1 "GND" V 13400 8300 50  0000 R CNN
F 2 "" H 13500 8300 50  0001 C CNN
F 3 "" H 13500 8300 50  0001 C CNN
	1    13500 8300
	0    -1   -1   0   
$EndComp
Wire Wire Line
	13500 7400 13400 7400
Wire Wire Line
	13500 7500 13400 7500
Wire Wire Line
	13500 7600 13400 7600
Wire Wire Line
	13500 7800 13400 7800
Wire Wire Line
	13500 8300 13400 8300
Wire Bus Line
	13200 1400 14050 1400
$Comp
L power:+5V #PWR028
U 1 1 65B157BA
P 12400 1100
F 0 "#PWR028" H 12400 950 50  0001 C CNN
F 1 "+5V" H 12415 1273 50  0000 C CNN
F 2 "" H 12400 1100 50  0001 C CNN
F 3 "" H 12400 1100 50  0001 C CNN
	1    12400 1100
	1    0    0    -1  
$EndComp
Wire Wire Line
	12400 1200 12400 1100
$Comp
L power:+5V #PWR030
U 1 1 65B281BB
P 12400 3700
F 0 "#PWR030" H 12400 3550 50  0001 C CNN
F 1 "+5V" H 12415 3873 50  0000 C CNN
F 2 "" H 12400 3700 50  0001 C CNN
F 3 "" H 12400 3700 50  0001 C CNN
	1    12400 3700
	1    0    0    -1  
$EndComp
Wire Wire Line
	12400 3800 12400 3700
$Comp
L power:GND #PWR029
U 1 1 65B39F64
P 12400 2900
F 0 "#PWR029" H 12400 2650 50  0001 C CNN
F 1 "GND" V 12405 2772 50  0000 R CNN
F 2 "" H 12400 2900 50  0001 C CNN
F 3 "" H 12400 2900 50  0001 C CNN
	1    12400 2900
	1    0    0    -1  
$EndComp
$Comp
L power:GND #PWR031
U 1 1 65B3A41C
P 12400 5500
F 0 "#PWR031" H 12400 5250 50  0001 C CNN
F 1 "GND" V 12405 5372 50  0000 R CNN
F 2 "" H 12400 5500 50  0001 C CNN
F 3 "" H 12400 5500 50  0001 C CNN
	1    12400 5500
	1    0    0    -1  
$EndComp
Wire Wire Line
	12400 2800 12400 2900
Wire Wire Line
	12400 5400 12400 5500
Wire Bus Line
	11600 5900 13700 5900
Connection ~ 11600 5900
Wire Wire Line
	11900 6300 10700 6300
Wire Wire Line
	2500 5050 2400 5050
Wire Wire Line
	2500 5150 2400 5150
Wire Wire Line
	2500 5250 2400 5250
Connection ~ 2400 5050
Wire Wire Line
	2400 5050 2250 5050
$Comp
L power:PWR_FLAG #FLG01
U 1 1 65BDEFD5
P 2400 4950
F 0 "#FLG01" H 2400 5025 50  0001 C CNN
F 1 "PWR_FLAG" H 2400 5123 50  0000 C CNN
F 2 "" H 2400 4950 50  0001 C CNN
F 3 "~" H 2400 4950 50  0001 C CNN
	1    2400 4950
	1    0    0    -1  
$EndComp
$Comp
L power:PWR_FLAG #FLG02
U 1 1 65BDF7B9
P 2400 5350
F 0 "#FLG02" H 2400 5425 50  0001 C CNN
F 1 "PWR_FLAG" H 2400 5523 50  0000 C CNN
F 2 "" H 2400 5350 50  0001 C CNN
F 3 "~" H 2400 5350 50  0001 C CNN
	1    2400 5350
	-1   0    0    1   
$EndComp
Wire Wire Line
	2400 4950 2400 5050
Wire Wire Line
	2400 5350 2400 5250
Connection ~ 2400 5250
Wire Wire Line
	2400 5250 2250 5250
$Comp
L power:GND #PWR041
U 1 1 65C0456F
P 2250 5250
F 0 "#PWR041" H 2250 5000 50  0001 C CNN
F 1 "GND" V 2255 5122 50  0000 R CNN
F 2 "" H 2250 5250 50  0001 C CNN
F 3 "" H 2250 5250 50  0001 C CNN
	1    2250 5250
	0    1    1    0   
$EndComp
Text Notes 2350 6000 0    100  ~ 0
IDE power\n(+5V only)
Text Notes 7700 3000 0    100  ~ 0
IDE LED pulse stretcher
Text Notes 9150 4750 0    100  ~ 0
decode
Text Notes 8450 8000 0    100  ~ 0
clock\ncontrol
Text Notes 10100 3250 0    100  ~ 0
local\naddress bus
Text Notes 13250 1350 0    100  ~ 0
local \ndata bus
$Comp
L Device:C C1
U 1 1 65C551FB
P 3400 1700
F 0 "C1" H 3450 1800 50  0000 L CNN
F 1 "100nF" H 3450 1600 50  0000 L CNN
F 2 "Capacitor_THT:C_Disc_D5.0mm_W2.5mm_P5.00mm" H 3438 1550 50  0001 C CNN
F 3 "~" H 3400 1700 50  0001 C CNN
	1    3400 1700
	1    0    0    -1  
$EndComp
$Comp
L Device:C C2
U 1 1 65C67F2E
P 3700 1700
F 0 "C2" H 3750 1800 50  0000 L CNN
F 1 "100nF" H 3750 1600 50  0000 L CNN
F 2 "Capacitor_THT:C_Disc_D5.0mm_W2.5mm_P5.00mm" H 3738 1550 50  0001 C CNN
F 3 "~" H 3700 1700 50  0001 C CNN
	1    3700 1700
	1    0    0    -1  
$EndComp
$Comp
L Device:C C3
U 1 1 65C8CFE3
P 4000 1700
F 0 "C3" H 4050 1800 50  0000 L CNN
F 1 "100nF" H 4050 1600 50  0000 L CNN
F 2 "Capacitor_THT:C_Disc_D5.0mm_W2.5mm_P5.00mm" H 4038 1550 50  0001 C CNN
F 3 "~" H 4000 1700 50  0001 C CNN
	1    4000 1700
	1    0    0    -1  
$EndComp
$Comp
L Device:C C4
U 1 1 65C8CFE9
P 4300 1700
F 0 "C4" H 4350 1800 50  0000 L CNN
F 1 "100nF" H 4350 1600 50  0000 L CNN
F 2 "Capacitor_THT:C_Disc_D5.0mm_W2.5mm_P5.00mm" H 4338 1550 50  0001 C CNN
F 3 "~" H 4300 1700 50  0001 C CNN
	1    4300 1700
	1    0    0    -1  
$EndComp
$Comp
L Device:C C5
U 1 1 65C9F1B0
P 4600 1700
F 0 "C5" H 4650 1800 50  0000 L CNN
F 1 "100nF" H 4650 1600 50  0000 L CNN
F 2 "Capacitor_THT:C_Disc_D5.0mm_W2.5mm_P5.00mm" H 4638 1550 50  0001 C CNN
F 3 "~" H 4600 1700 50  0001 C CNN
	1    4600 1700
	1    0    0    -1  
$EndComp
$Comp
L Device:C C6
U 1 1 65C9F1B6
P 4900 1700
F 0 "C6" H 4950 1800 50  0000 L CNN
F 1 "100nF" H 4950 1600 50  0000 L CNN
F 2 "Capacitor_THT:C_Disc_D5.0mm_W2.5mm_P5.00mm" H 4938 1550 50  0001 C CNN
F 3 "~" H 4900 1700 50  0001 C CNN
	1    4900 1700
	1    0    0    -1  
$EndComp
Wire Wire Line
	4900 1550 4600 1550
Connection ~ 3400 1550
Wire Wire Line
	3400 1550 3200 1550
Connection ~ 3700 1550
Wire Wire Line
	3700 1550 3400 1550
Connection ~ 4000 1550
Wire Wire Line
	4000 1550 3700 1550
Connection ~ 4300 1550
Wire Wire Line
	4300 1550 4000 1550
Connection ~ 4600 1550
Wire Wire Line
	4600 1550 4300 1550
Wire Wire Line
	4900 1850 4600 1850
Connection ~ 3400 1850
Wire Wire Line
	3400 1850 3200 1850
Connection ~ 3700 1850
Wire Wire Line
	3700 1850 3400 1850
Connection ~ 4000 1850
Wire Wire Line
	4000 1850 3700 1850
Connection ~ 4300 1850
Wire Wire Line
	4300 1850 4000 1850
Connection ~ 4600 1850
Wire Wire Line
	4600 1850 4300 1850
$Comp
L power:+5V #PWR01
U 1 1 65CE7BBB
P 3200 1550
F 0 "#PWR01" H 3200 1400 50  0001 C CNN
F 1 "+5V" H 3215 1723 50  0000 C CNN
F 2 "" H 3200 1550 50  0001 C CNN
F 3 "" H 3200 1550 50  0001 C CNN
	1    3200 1550
	0    -1   -1   0   
$EndComp
$Comp
L power:GND #PWR02
U 1 1 65CE836D
P 3200 1850
F 0 "#PWR02" H 3200 1600 50  0001 C CNN
F 1 "GND" V 3205 1722 50  0000 R CNN
F 2 "" H 3200 1850 50  0001 C CNN
F 3 "" H 3200 1850 50  0001 C CNN
	1    3200 1850
	0    1    1    0   
$EndComp
$Comp
L Device:C C9
U 1 1 653E9301
P 4900 2600
F 0 "C9" H 4950 2700 50  0000 L CNN
F 1 "100uF" H 4950 2500 50  0000 L CNN
F 2 "Capacitor_SMD:C_1206_3216Metric_Pad1.33x1.80mm_HandSolder" H 4938 2450 50  0001 C CNN
F 3 "~" H 4900 2600 50  0001 C CNN
	1    4900 2600
	1    0    0    -1  
$EndComp
$Comp
L Device:C C11
U 1 1 653E9BC5
P 5500 2600
F 0 "C11" H 5550 2700 50  0000 L CNN
F 1 "100uF" H 5550 2500 50  0000 L CNN
F 2 "Capacitor_SMD:C_1206_3216Metric_Pad1.33x1.80mm_HandSolder" H 5538 2450 50  0001 C CNN
F 3 "~" H 5500 2600 50  0001 C CNN
	1    5500 2600
	1    0    0    -1  
$EndComp
$Comp
L Device:C C13
U 1 1 653EA06F
P 4600 3000
F 0 "C13" H 4650 3100 50  0000 L CNN
F 1 "100uF" H 4650 2900 50  0000 L CNN
F 2 "Capacitor_SMD:C_1206_3216Metric_Pad1.33x1.80mm_HandSolder" H 4638 2850 50  0001 C CNN
F 3 "~" H 4600 3000 50  0001 C CNN
	1    4600 3000
	1    0    0    -1  
$EndComp
$Comp
L Device:C C15
U 1 1 653EA51F
P 5200 3000
F 0 "C15" H 5250 3100 50  0000 L CNN
F 1 "100uF" H 5250 2900 50  0000 L CNN
F 2 "Capacitor_SMD:C_1206_3216Metric_Pad1.33x1.80mm_HandSolder" H 5238 2850 50  0001 C CNN
F 3 "~" H 5200 3000 50  0001 C CNN
	1    5200 3000
	1    0    0    -1  
$EndComp
$Comp
L Device:C C17
U 1 1 653EA8A2
P 5800 3000
F 0 "C17" H 5850 3100 50  0000 L CNN
F 1 "100uF" H 5850 2900 50  0000 L CNN
F 2 "Capacitor_SMD:C_1206_3216Metric_Pad1.33x1.80mm_HandSolder" H 5838 2850 50  0001 C CNN
F 3 "~" H 5800 3000 50  0001 C CNN
	1    5800 3000
	1    0    0    -1  
$EndComp
$Comp
L Device:C C10
U 1 1 653EF426
P 5200 2600
F 0 "C10" H 5250 2700 50  0000 L CNN
F 1 "100uF" H 5250 2500 50  0000 L CNN
F 2 "Capacitor_SMD:C_1206_3216Metric_Pad1.33x1.80mm_HandSolder" H 5238 2450 50  0001 C CNN
F 3 "~" H 5200 2600 50  0001 C CNN
	1    5200 2600
	1    0    0    -1  
$EndComp
$Comp
L Device:C C12
U 1 1 653EF42C
P 5800 2600
F 0 "C12" H 5850 2700 50  0000 L CNN
F 1 "100uF" H 5850 2500 50  0000 L CNN
F 2 "Capacitor_SMD:C_1206_3216Metric_Pad1.33x1.80mm_HandSolder" H 5838 2450 50  0001 C CNN
F 3 "~" H 5800 2600 50  0001 C CNN
	1    5800 2600
	1    0    0    -1  
$EndComp
$Comp
L Device:C C14
U 1 1 653EF432
P 4900 3000
F 0 "C14" H 4950 3100 50  0000 L CNN
F 1 "100uF" H 4950 2900 50  0000 L CNN
F 2 "Capacitor_SMD:C_1206_3216Metric_Pad1.33x1.80mm_HandSolder" H 4938 2850 50  0001 C CNN
F 3 "~" H 4900 3000 50  0001 C CNN
	1    4900 3000
	1    0    0    -1  
$EndComp
$Comp
L Device:C C16
U 1 1 653EF438
P 5500 3000
F 0 "C16" H 5550 3100 50  0000 L CNN
F 1 "100uF" H 5550 2900 50  0000 L CNN
F 2 "Capacitor_SMD:C_1206_3216Metric_Pad1.33x1.80mm_HandSolder" H 5538 2850 50  0001 C CNN
F 3 "~" H 5500 3000 50  0001 C CNN
	1    5500 3000
	1    0    0    -1  
$EndComp
$Comp
L Device:C C8
U 1 1 653EF43E
P 4600 2600
F 0 "C8" H 4650 2700 50  0000 L CNN
F 1 "100uF" H 4650 2500 50  0000 L CNN
F 2 "Capacitor_SMD:C_1206_3216Metric_Pad1.33x1.80mm_HandSolder" H 4638 2450 50  0001 C CNN
F 3 "~" H 4600 2600 50  0001 C CNN
	1    4600 2600
	1    0    0    -1  
$EndComp
Connection ~ 4600 2450
Wire Wire Line
	4600 2450 4900 2450
Connection ~ 4900 2450
Wire Wire Line
	4900 2450 5200 2450
Connection ~ 5200 2450
Wire Wire Line
	5200 2450 5500 2450
Connection ~ 5500 2450
Wire Wire Line
	5500 2450 5800 2450
Wire Wire Line
	5800 3150 5500 3150
Connection ~ 4600 3150
Wire Wire Line
	4600 3150 4400 3150
Connection ~ 4900 3150
Wire Wire Line
	4900 3150 4600 3150
Connection ~ 5200 3150
Wire Wire Line
	5200 3150 4900 3150
Connection ~ 5500 3150
Wire Wire Line
	5500 3150 5200 3150
Wire Wire Line
	4400 2800 4600 2800
Wire Wire Line
	4600 2850 4600 2800
Wire Wire Line
	4900 2850 4900 2800
Wire Wire Line
	5200 2850 5200 2800
Wire Wire Line
	5500 2850 5500 2800
Wire Wire Line
	5800 2850 5800 2800
Connection ~ 5800 2800
Wire Wire Line
	5800 2800 5800 2750
Connection ~ 5500 2800
Wire Wire Line
	5500 2800 5800 2800
Wire Wire Line
	5500 2800 5500 2750
Connection ~ 5200 2800
Wire Wire Line
	5200 2800 5500 2800
Wire Wire Line
	5200 2800 5200 2750
Connection ~ 4900 2800
Wire Wire Line
	4900 2800 5200 2800
Wire Wire Line
	4900 2800 4900 2750
Connection ~ 4600 2800
Wire Wire Line
	4600 2800 4900 2800
Wire Wire Line
	4400 2450 4600 2450
$Comp
L power:GND #PWR04
U 1 1 6550BBFD
P 4400 2800
F 0 "#PWR04" H 4400 2550 50  0001 C CNN
F 1 "GND" V 4405 2672 50  0000 R CNN
F 2 "" H 4400 2800 50  0001 C CNN
F 3 "" H 4400 2800 50  0001 C CNN
	1    4400 2800
	0    1    1    0   
$EndComp
$Comp
L power:+5V #PWR03
U 1 1 6550C153
P 4400 2450
F 0 "#PWR03" H 4400 2300 50  0001 C CNN
F 1 "+5V" H 4415 2623 50  0000 C CNN
F 2 "" H 4400 2450 50  0001 C CNN
F 3 "" H 4400 2450 50  0001 C CNN
	1    4400 2450
	0    -1   -1   0   
$EndComp
$Comp
L power:+5V #PWR05
U 1 1 6550C648
P 4400 3150
F 0 "#PWR05" H 4400 3000 50  0001 C CNN
F 1 "+5V" H 4415 3323 50  0000 C CNN
F 2 "" H 4400 3150 50  0001 C CNN
F 3 "" H 4400 3150 50  0001 C CNN
	1    4400 3150
	0    -1   -1   0   
$EndComp
Text Notes 3500 2050 0    100  ~ 0
chip & oscillator decoupling
Text Notes 4000 3400 0    100  ~ 0
IDE & power stabilization
Wire Wire Line
	11900 5000 11200 5000
Connection ~ 11200 5000
Wire Wire Line
	11200 5000 11200 7500
Wire Wire Line
	11200 2400 11900 2400
Text Label 11750 5000 0    50   ~ 0
~DIOW
Text Label 11700 2400 0    50   ~ 0
~DIOW
Wire Wire Line
	11900 5100 10000 5100
Wire Wire Line
	11900 2500 10000 2500
Connection ~ 10000 2500
Wire Wire Line
	10000 2500 10000 1500
Text Label 10700 2500 2    50   ~ 0
~IDEVALID
Text Label 10700 5100 2    50   ~ 0
~IDEVALID
$Comp
L power:GND #PWR037
U 1 1 65632B6D
P 13550 6400
F 0 "#PWR037" H 13550 6150 50  0001 C CNN
F 1 "GND" V 13650 6450 50  0000 R CNN
F 2 "" H 13550 6400 50  0001 C CNN
F 3 "" H 13550 6400 50  0001 C CNN
	1    13550 6400
	0    -1   -1   0   
$EndComp
Wire Wire Line
	13400 6400 13550 6400
$Comp
L power:GND #PWR038
U 1 1 654051EA
P 14300 1100
F 0 "#PWR038" H 14300 850 50  0001 C CNN
F 1 "GND" V 14305 972 50  0000 R CNN
F 2 "" H 14300 1100 50  0001 C CNN
F 3 "" H 14300 1100 50  0001 C CNN
	1    14300 1100
	0    1    1    0   
$EndComp
$Comp
L power:GND #PWR039
U 1 1 65405C16
P 14300 1200
F 0 "#PWR039" H 14300 950 50  0001 C CNN
F 1 "GND" V 14305 1072 50  0000 R CNN
F 2 "" H 14300 1200 50  0001 C CNN
F 3 "" H 14300 1200 50  0001 C CNN
	1    14300 1200
	0    1    1    0   
$EndComp
$Comp
L power:GND #PWR040
U 1 1 65405E6B
P 14300 1300
F 0 "#PWR040" H 14300 1050 50  0001 C CNN
F 1 "GND" V 14305 1172 50  0000 R CNN
F 2 "" H 14300 1300 50  0001 C CNN
F 3 "" H 14300 1300 50  0001 C CNN
	1    14300 1300
	0    1    1    0   
$EndComp
Wire Wire Line
	14400 1100 14300 1100
Wire Wire Line
	14400 1200 14300 1200
Wire Wire Line
	14400 1300 14300 1300
$Comp
L power:+5V #PWR011
U 1 1 6553C16B
P 6700 4800
F 0 "#PWR011" H 6700 4650 50  0001 C CNN
F 1 "+5V" V 6700 5000 50  0000 C CNN
F 2 "" H 6700 4800 50  0001 C CNN
F 3 "" H 6700 4800 50  0001 C CNN
	1    6700 4800
	0    1    1    0   
$EndComp
$Comp
L power:GND #PWR012
U 1 1 655770D8
P 6700 4900
F 0 "#PWR012" H 6700 4650 50  0001 C CNN
F 1 "GND" V 6705 4772 50  0000 R CNN
F 2 "" H 6700 4900 50  0001 C CNN
F 3 "" H 6700 4900 50  0001 C CNN
	1    6700 4900
	0    -1   -1   0   
$EndComp
$Comp
L power:GND #PWR013
U 1 1 655779D6
P 6700 5000
F 0 "#PWR013" H 6700 4750 50  0001 C CNN
F 1 "GND" V 6705 4872 50  0000 R CNN
F 2 "" H 6700 5000 50  0001 C CNN
F 3 "" H 6700 5000 50  0001 C CNN
	1    6700 5000
	0    -1   -1   0   
$EndComp
Wire Wire Line
	6700 4800 6600 4800
Wire Wire Line
	6700 4900 6600 4900
Wire Wire Line
	6700 5000 6600 5000
Wire Wire Line
	6600 4100 6950 4100
Wire Wire Line
	6600 4400 8200 4400
Wire Wire Line
	6600 4500 8200 4500
Text Label 6900 4100 2    50   ~ 0
IDE_LED
Text Label 6600 4200 0    50   ~ 0
~LBADDRIN
Text Label 6600 4300 0    50   ~ 0
~LBADROUT
Text Label 6600 4600 0    50   ~ 0
SELCLK
Text Label 2450 5050 0    50   ~ 0
VCC
Text Notes 650  11050 0    59   ~ 0
IDE notes:\n\nThe IDE interface responds to I/O address range 0xexxx, since for laziness only \naddress bits ABC..ABF are decoded. This I/O address space conflicts with the \nAMX controller P516 (a multiport serial I/O card for connecting  terminals?). \nHowever, since no further information on this card could be found, it was \ndeciced to just acceppt this I/O address conflict.\n\nSince 0xexxx belongs to system address space X1 it needs to be relocated to \nlocal bus address space by asserting /LB_ADDR in order to disable the system \nbus data buffers during IDE accesses. This is necessary to avoid local data bus \ncontention during an IDE read operation. \n\nThe IDE interface is connected to the K2771 local bus with 74245 data buffers.\nTo avoid CPU wait states during IDE activity the READY signal to the CPU is asserted \nas soon as address decoding is done. This allows to complete IDE access in only \n4 CPU cycles.\n\nInterrupts and IORDY are not used. Having flash disks in mind there is also no +12V \npower passed to the drives. DMA is also not used.\n\n\nV30 clock generation & clock modes:\n\nThe D71011C generates the V30 CPU clock by dividing its input clock by 2.\nZVE ROM firmware 'ACT' is doing several tests of timer 0 (bus) clock speed\nvs. CPU clock speed. These tests are based on an 8086 running at 4.915 MHz and\nwill fail on a V30 running faster than 3.75 MHz. Therefore a slow clock mode \nis required for passing ACT.\n\nWhen ACT is done the V30 CPU can be switched to a faster clock of up to 16 MHz.\nClock rates above 10 MHz are experimental though, since the D71011C clock\ngenerator chip is rated at 10 MHz maximum clock speed. Also note that higher\nCPU clock speeds do not make much sense when using OPS K3571 due to wait\nstates required by slow memory access (keep in mind that OPS K3571 was \ndesigned for 4.915 MHz CPU clock).\n \nSwitching of the V30 CPU to fast clock speed is accomplished by use of the SELCLK \ninput. SELCLK is connected to unused Pin 40 (Port A, Bit 4) of 8255. Port A is input\nby default. By configuring it as an output, port Bit 4 can be used to change the clock\nspeed. The latched SLOWFF2 output is connected back to SELCLK via 1.5k resistor \nso that the value at SELCLK is not floating away when Port A is switched back to\nact as an input port. This allows to read out the value of SELCLK by software to \ndetermine the current CPU speed. The 1.5k resistor allows overwriting the value \nat SELCLK by the 8255 again if needed.
Text Notes 10550 1200 0    100  ~ 0
Bit 0..7 mirroring due\nto layout constraints
Wire Bus Line
	7850 3300 14050 3300
$Comp
L Logic_Programmable:GAL16V8 U4
U 1 1 654D5499
P 8700 4200
F 0 "U4" H 8400 4850 50  0000 C CNN
F 1 "GAL16V8" V 8700 4200 50  0000 C CNN
F 2 "Package_DIP:DIP-20_W7.62mm_Socket_LongPads" H 8700 4200 50  0001 C CNN
F 3 "" H 8700 4200 50  0001 C CNN
	1    8700 4200
	1    0    0    -1  
$EndComp
Wire Wire Line
	8200 3900 7950 3900
Wire Wire Line
	8200 3800 7950 3800
Wire Wire Line
	8200 3700 7950 3700
Entry Wire Line
	7850 3800 7950 3900
Entry Wire Line
	7850 3700 7950 3800
Entry Wire Line
	7850 3600 7950 3700
Wire Wire Line
	8200 4600 7450 4600
NoConn ~ 9200 3700
Wire Wire Line
	9200 3800 11200 3800
Connection ~ 11200 3800
Wire Wire Line
	11200 3800 11200 2400
Wire Wire Line
	11200 3800 11200 5000
Wire Wire Line
	11100 3900 9200 3900
Wire Wire Line
	11100 3900 11100 7600
Wire Wire Line
	11000 4000 9200 4000
Wire Wire Line
	11000 4000 11000 8700
Wire Wire Line
	10900 4100 9200 4100
Wire Wire Line
	10900 4100 10900 8000
Wire Wire Line
	10800 4200 9200 4200
Wire Wire Line
	10800 4200 10800 8100
Wire Wire Line
	9200 4300 10000 4300
Text Label 9200 4300 0    50   ~ 0
~IDEVALID
Wire Wire Line
	10000 4300 10000 5100
Connection ~ 10000 4300
Connection ~ 10000 5100
Wire Wire Line
	10000 2500 10000 4300
Wire Wire Line
	9200 4400 9900 4400
Wire Wire Line
	9900 4400 9900 5000
Wire Wire Line
	9900 5000 7350 5000
Wire Wire Line
	7350 5100 7350 6900
Wire Wire Line
	7350 5100 10000 5100
Wire Wire Line
	7450 4200 7450 4600
Wire Wire Line
	6600 4200 7450 4200
Wire Wire Line
	7350 4300 7350 5000
Wire Wire Line
	6600 4300 7350 4300
Wire Wire Line
	6600 4600 7250 4600
$Comp
L power:+5V #PWR020
U 1 1 656FF8EC
P 8700 3450
F 0 "#PWR020" H 8700 3300 50  0001 C CNN
F 1 "+5V" H 8800 3500 50  0000 C CNN
F 2 "" H 8700 3450 50  0001 C CNN
F 3 "" H 8700 3450 50  0001 C CNN
	1    8700 3450
	1    0    0    -1  
$EndComp
Wire Wire Line
	8700 3500 8700 3450
$Comp
L power:GND #PWR016
U 1 1 6571E32B
P 8600 4900
F 0 "#PWR016" H 8600 4650 50  0001 C CNN
F 1 "GND" V 8605 4772 50  0000 R CNN
F 2 "" H 8600 4900 50  0001 C CNN
F 3 "" H 8600 4900 50  0001 C CNN
	1    8600 4900
	0    1    1    0   
$EndComp
Wire Wire Line
	8700 4900 8600 4900
$Comp
L my_parts:GAL20RA10_DIP U5
U 1 1 657918D3
P 8700 7000
F 0 "U5" H 8400 7650 50  0000 C CNN
F 1 "GAL20RA10_DIP" V 8600 7000 50  0000 C CNN
F 2 "Package_DIP:DIP-24_W7.62mm_Socket_LongPads" H 8650 6900 50  0001 C CNN
F 3 "" H 8700 7000 50  0001 C CNN
	1    8700 7000
	1    0    0    -1  
$EndComp
Wire Wire Line
	6700 6800 8100 6800
Wire Wire Line
	7350 6900 8100 6900
Wire Wire Line
	7350 8700 7350 7000
Wire Wire Line
	7350 7000 8100 7000
Wire Wire Line
	7350 8700 9250 8700
Wire Wire Line
	7450 8600 9250 8600
Wire Wire Line
	7450 7100 8100 7100
Wire Wire Line
	7450 7100 7450 8600
Wire Wire Line
	8100 7200 5400 7200
Wire Wire Line
	5400 7200 5400 9950
Wire Wire Line
	8100 7300 7600 7300
Wire Wire Line
	7600 7300 7600 9550
Text Label 8100 7300 2    50   ~ 0
READYIN
Wire Wire Line
	9300 6600 10150 6600
Wire Wire Line
	10150 6600 10150 6200
Wire Wire Line
	9300 6700 10700 6700
Wire Wire Line
	10700 6300 10700 6700
Wire Wire Line
	9300 6800 10700 6800
Wire Wire Line
	10700 6800 10700 8200
Wire Wire Line
	9300 6900 10600 6900
Wire Wire Line
	10600 6900 10600 8600
Wire Wire Line
	9300 7000 10150 7000
Wire Wire Line
	10150 7000 10150 9050
Wire Wire Line
	7450 5800 7450 6700
Wire Wire Line
	7450 6700 8100 6700
Wire Wire Line
	7250 6200 7250 9550
Wire Wire Line
	7250 6200 10150 6200
Wire Wire Line
	8100 6600 7550 6600
Text Label 8100 6600 2    50   ~ 0
SELCLK
Wire Wire Line
	7250 4600 7250 5700
Wire Wire Line
	7550 5700 7250 5700
Wire Wire Line
	9300 7500 9400 7500
Wire Wire Line
	10000 7300 10250 7300
Wire Wire Line
	7550 5700 10250 5700
Connection ~ 7550 5700
Wire Wire Line
	7550 5700 7550 6600
Wire Wire Line
	10250 5700 10250 7300
$Comp
L Device:C C7
U 1 1 65BE911E
P 5200 1700
F 0 "C7" H 5250 1800 50  0000 L CNN
F 1 "100nF" H 5250 1600 50  0000 L CNN
F 2 "Capacitor_THT:C_Disc_D5.0mm_W2.5mm_P5.00mm" H 5238 1550 50  0001 C CNN
F 3 "~" H 5200 1700 50  0001 C CNN
	1    5200 1700
	1    0    0    -1  
$EndComp
Wire Wire Line
	5200 1550 4900 1550
Connection ~ 4900 1550
Wire Wire Line
	5200 1850 4900 1850
Connection ~ 4900 1850
Wire Wire Line
	4600 2800 4600 2750
$Comp
L Connector:Conn_01x02_Male J1
U 1 1 65CB171C
P 2750 4000
F 0 "J1" H 2722 3882 50  0000 R CNN
F 1 "Conn_01x02_Male" H 2722 3973 50  0000 R CNN
F 2 "Connector_PinHeader_2.54mm:PinHeader_1x02_P2.54mm_Horizontal" H 2750 4000 50  0001 C CNN
F 3 "~" H 2750 4000 50  0001 C CNN
	1    2750 4000
	-1   0    0    1   
$EndComp
Text Label 2550 3900 2    50   ~ 0
GND
Text Label 2550 4000 2    50   ~ 0
EXTCLKIN
Wire Wire Line
	2100 4000 2550 4000
Wire Wire Line
	2100 3900 2550 3900
Text Notes 2450 4250 0    100  ~ 0
Debug
$Comp
L Device:C C20
U 1 1 65E637A8
P 5500 1700
F 0 "C20" H 5550 1800 50  0000 L CNN
F 1 "100nF" H 5550 1600 50  0000 L CNN
F 2 "Capacitor_THT:C_Disc_D5.0mm_W2.5mm_P5.00mm" H 5538 1550 50  0001 C CNN
F 3 "~" H 5500 1700 50  0001 C CNN
	1    5500 1700
	1    0    0    -1  
$EndComp
$Comp
L Device:C C21
U 1 1 65E63CCF
P 5800 1700
F 0 "C21" H 5850 1800 50  0000 L CNN
F 1 "100nF" H 5850 1600 50  0000 L CNN
F 2 "Capacitor_THT:C_Disc_D5.0mm_W2.5mm_P5.00mm" H 5838 1550 50  0001 C CNN
F 3 "~" H 5800 1700 50  0001 C CNN
	1    5800 1700
	1    0    0    -1  
$EndComp
Wire Wire Line
	5200 1550 5500 1550
Connection ~ 5200 1550
Connection ~ 5500 1550
Wire Wire Line
	5500 1550 5800 1550
Wire Wire Line
	5200 1850 5500 1850
Connection ~ 5200 1850
Connection ~ 5500 1850
Wire Wire Line
	5500 1850 5800 1850
$Comp
L my_connectors:v30ide_ide_pwr_conn CN4
U 1 1 65570B0F
P 2950 5100
F 0 "CN4" H 2850 5300 50  0000 L CNN
F 1 "v30ide_ide_pwr_conn" H 2800 4750 50  0000 L CNN
F 2 "my_footprints:v30ide_ide_pwr_conn" H 2900 4800 60  0001 C CNN
F 3 "" H 3000 5350 60  0000 C CNN
	1    2950 5100
	1    0    0    -1  
$EndComp
$Comp
L power:+5V #PWR042
U 1 1 65C050B1
P 2250 5050
F 0 "#PWR042" H 2250 4900 50  0001 C CNN
F 1 "+5V" H 2265 5223 50  0000 C CNN
F 2 "" H 2250 5050 50  0001 C CNN
F 3 "" H 2250 5050 50  0001 C CNN
	1    2250 5050
	0    -1   -1   0   
$EndComp
Wire Wire Line
	2400 5150 2400 5250
Wire Bus Line
	9350 8700 9350 8900
Wire Bus Line
	7850 3300 7850 4200
Wire Bus Line
	14050 3300 14050 8900
Wire Bus Line
	11600 5900 11600 7100
Wire Bus Line
	13700 5900 13700 7100
Wire Bus Line
	13200 1400 13200 4700
Wire Bus Line
	14050 1400 14050 2900
Wire Bus Line
	11600 1600 11600 5900
$EndSCHEMATC
