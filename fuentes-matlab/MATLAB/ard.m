clc
clear
Mcu=serialport('COM4',9600);
% Creamos la figura y el boton
Fig=uifigure('Name','Control Pin_Out');
Button=uibutton(Fig,'Text','Activar Pin_Out','Position',[225,200,100,50]);
%creamos una funcion de callbacj para el boton
Button.ButtonPushedFcn=@(Button,event) Toggle_Pin_Out(Mcu, Button);
%funcion para activar o desactivar el Pin_Out
function Toggle_Pin_Out(Mcu,Button)
if strcmp(Button.Text,'Activar Pin_Out')
    Button.Text='Desactivar Pin_Out';
    write(Mcu,'1','char'); %enviar '1' para activar Pin_Out
else
    Button.Text='Activar Pin_Out';
    write(Mcu,'0','char'); %enviar '0' para desactivar Pin_Out
end
end
