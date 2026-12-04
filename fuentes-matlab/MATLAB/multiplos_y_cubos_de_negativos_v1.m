clc
clear
Array=[5 17 -3 8 0 -1 12 15 20 -6 6 4 -7 16];
Data_Pos=zeros; P=0;Num_Divisible=zeros;P1=0;
Data_Neg=zeros; P2=0;
for i=1:length(Array)
    if(Array(i)>0)
       P=P+1;
        Data_Pos(P)=Array(i);
        if(mod(Array(i),3)==0)||mod(Array(i),5==0)%mod: funcion comparar, con quien quiero evaluar
            P1=P1+1;
            Num_Divisible(P1)=Array(i)*2;
        end
    else
if(Array(i)>-5&&Array(i)~=0)
    P2=P2+1;
    Data_Neg(P2)=Array(i)^3;
end
    end
end
for i=1:length(Num_Divisible)
fprintf('Los numeros divisibles son: %d \n ',Num_Divisible(i));
end
for i=1:length(Data_Neg)
    fprintf('El cubo de los numeros negativos son: %d \n ',Data_Neg(i));
end
     
