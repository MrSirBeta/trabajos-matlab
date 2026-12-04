clear
close all
clc

R=6;
L=100e-6;
C=50e-6;
Vg=12;
V=6;
D=V/Vg; 
IL=V/R; 

Am=[0 -1/L; 1/C -1/(R*C)];
Bm=[Vg/L D/L; 0 0];
Cm=[0 1];
Dm=[0 0];

Sys=ss(Am, Bm, Cm, Dm);

G=tf(Sys);
Gd=G(1);
GVg=G(2);








