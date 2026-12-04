clear
clc

% BUCK
Vg=30;
V=15;
IL=3;
Fs=70000;
D_IL=0.2*IL
D_Vc=0.05*V

MD_BUCK=V/Vg
D_BUCK=MD_BUCK
R_BUCK=V/IL
T=1/Fs
C_BUCK=(D_IL*T)/(8*D_Vc)
L_BUCK=(Vg-V)*D_BUCK*T/(2*D_IL)
IT_BUCK=D_IL+IL

L_buck_corregido=220.0e-06;
D_IL_CORREGIDO=((Vg-V)*D_BUCK*T)/(2*L_buck_corregido)
C_BUCK_CORREGIDO=(D_IL_CORREGIDO*T)/(8*D_Vc)

Il_buck=(Vg*D_BUCK)/(R_BUCK+0.04)
R_buck_corregido=V/Il_buck

Vl_buck=-Il_buck*0.04-V+Vg
Ic_buck=Il_buck-(V/R_buck_corregido)
Vc_buck=V
IT_BUCK_CORREGIDO=Il_buck+D_IL_CORREGIDO


% BOOST

Vg_BOOST=24;
V_BOOST=48;
D_BOOST=1-(Vg_BOOST/V_BOOST)
MD_BOOST=1/(1-D_BOOST)
Io_BOOST=1;
Fs_BOOST=70000;
R_BOOST=V_BOOST/Io_BOOST
IL_BOOST=V_BOOST/(R_BOOST*(1-D_BOOST))
D_IL_BOOST=0.2*IL_BOOST
D_Vc_BOOST=0.05*V_BOOST


T_BOOST=1/Fs_BOOST
C_BOOST=(V_BOOST*D_BOOST*T_BOOST)/(2*R_BOOST*D_Vc_BOOST)
L_BOOST=Vg_BOOST*D_BOOST*T_BOOST/(2*D_IL_BOOST)
IT_BOOST=D_IL_BOOST+IL_BOOST

L_boost_corregido=220.0e-06;
D_IL_boost_CORREGIDO=((Vg)*D_BOOST*T)/(2*L_boost_corregido)
