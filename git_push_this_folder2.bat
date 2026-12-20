@echo off
setlocal
git config --global user.email "hsko85@empas.com"

rem https://stackoverflow.com/questions/17605767/create-list-or-arrays-in-windows-batch


set gitcmd=git push
set cmt_msg=batch
set lll=---------------------------------------------------------------------------------

@echo off
echo %lll%

cd
	   
rem add all Untracked files
git add .

rem put tracked files to staging area
	   
rem to automatically "add" changes from all known files and to automatically "rm" files in the index 
rem that have been removed from the working tree, and then perform the actual commit;
git commit -a -m %cmt_msg%
%gitcmd%
set "push_exit=%errorlevel%"
echo %lll%


rem Preserve the Git push exit code and pause only when no argument was supplied.
if not "%~1"=="" exit /b %push_exit%
if not "%1"=="" exit /b %push_exit%
pause
exit /b %push_exit%
