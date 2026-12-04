clc
clear
Data_temp=randi([48 93],1,30); %randi genera datos aleatorios en un intervalo en una columna, 30 datos
Num_day1=0; Num_day2=0; Dates=zeros; %variable ceros puede crecer su direccion
p=0;
for i=1:length(Data_temp)
    if(Data_temp(i)>75)
        Num_day1=Num_day1+1;
    elseif(Data_temp(i)>=65&&Data_temp(i)<=80)
        Num_day2=Num_day2+1;
    elseif(Data_temp(i)>=50&&Data_temp(i)<=60)
        p=p+1;
        Dates(p)=i; %no puedo usar Dates(i) porque no se va acumplir las condiciones en todas las iteraciones
    end
end
fprintf('Numero de dias mayores a 75°F: %d \n',Num_day1);
fprintf('Numero de dias entre 65°F y 80°F: %d \n',Num_day2);
fprintf('Dias del mes con temperaturas entre 50°F y 60°F: ') % el %d indica que en ese espacio se va a almacenar una variable numerica tipo for
% . ...,Num-dayx significa que de ahi saco la información
for j=1:length(Dates) % Siempre que voy a imprimir un vector tengo que hacer un ciclo for
    fprintf('%d ',Dates(j));
end
