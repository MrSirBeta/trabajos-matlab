clc
clear
Temp_NY = [31 26 30 33 33 39 41 41 34 33 45 42 36 39 37 45 43 36 41 37 32 32 35 42 38 33 40 37 36 50 51];
Temp_Anc = [37 24 28 25 21 28 46 37 36 20 24 31 34 40 43 36 34 41 42 35 38 36 35 33 42 42 37 26 20 25 31];
Sum_Temp_NY = 0;
Sum_Temp_Anc =0;
Num_Days_Down_NY = 0;
Num_Days_Down_Anc =0;
Num = 0; Dates = zeros;
Num_1 = 0; Dates_1 = zeros;
p=0; Dates_3=zeros; l=0; Dates_2=zeros;
for i = 1:length(Temp_NY)
Sum_Temp_NY = Sum_Temp_NY + Temp_NY(i);
Sum_Temp_Anc = Sum_Temp_Anc + Temp_Anc(i);
end
Prom_Temp_NY = Sum_Temp_NY / length(Temp_NY);
Prom_Temp_Anc = Sum_Temp_Anc / length(Temp_Anc);
for i = 1:length(Temp_NY)
if(Temp_NY(i) < Prom_Temp_NY)
Num_Days_Down_NY = Num_Days_Down_NY + 1;
end
if(Temp_Anc(i) < Prom_Temp_Anc)
Num_Days_Down_Anc = Num_Days_Down_Anc + 1;
end
if(Temp_NY(i) < Temp_Anc(i))
Num = Num + 1;
Dates(Num) = i;
elseif (Temp_NY(i) == Temp_Anc(i))
Num_1 = Num_1 + 1;
Dates_1(Num_1) = i;
end
end
fprintf(['El número de días que la temperatura de NY estuvo por debajo del promedio' ...
' de %f °F = %d \n'],Prom_Temp_NY, Num_Days_Down_NY)
fprintf(['El número de días que la temperatura de ANC estuvo por debajo del promedio' ...
' de %f °F = %d \n'],Prom_Temp_Anc, Num_Days_Down_Anc )
fprintf(['El número de días y que días la temperatura de NY estuvo por debajo de ' ...
'la temperatura de Anc: %d días, los días : %s \n'],  Num, sprintf('%d ', Dates));
fprintf(['El número de días y que días la temperatura de NY fue igual a la ' ...
'temperatura de Anc: %d días, los días %s \n'], Num_1, sprintf('%d ', Dates_1));
Num_Search = input('\nIngrese el dato de temperatura a buscar= ');
for i=1:length(Temp_NY)
if(Num_Search==Temp_NY(i))
p=p+1;
Dates_3(p)=i;
end
if(Num_Search==Temp_Anc(i))
l=l+1;
Dates_2(l)=i;
end
end
fprintf(['El número de días en que la temperatura de NY es igual a la buscada ' ...
': %d días, los días : %s \n'], p, sprintf('%d ', Dates_3));
fprintf(['El número de días en que la temperatura de ANC es igual a la buscada ' ...
': %d días, los días : %s \n'], l, sprintf('%d ', Dates_2))
