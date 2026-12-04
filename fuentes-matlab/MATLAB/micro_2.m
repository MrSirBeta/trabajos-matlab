clear
clc
Matrix=[1 4 5;-2 -7 3;-5 11 10];
T=size(Matrix); Data_Neg=zeros; D=0;C=0;Data_Pos=zeros;
for i=1:T(1)
    for j=1:T(2)
if(Matrix(i,j)<0)
    D=D+1;
    Data_Neg(D)=Matrix(i,j); %con la D estoy jugando en la posicion de la lista D, pero con i,j estoy jugando con la posicion de la matrix
else
    C=C+1;
    Data_Pos(C)=Matrix(i,j);

end
    end 
end
disp(Data_Neg) % disp es display o mostrar en pantalla
disp(Data_Pos)


