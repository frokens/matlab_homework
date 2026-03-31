%{
n=input('Enter：');
if n<2
    error('message');
else
    n=2;
end
%}

%%{
n=input('Enter：');
if n<2
%     errordlg('Not enough input data','Data Error');
    warning('message');
else
    n=2;
end
%%}