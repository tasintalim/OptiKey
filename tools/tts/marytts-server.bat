@echo off
rem OptiKey starts "...\bin\marytts-server.bat" when MaryTTS is on. This starts the
rem local Turkmen voice (MMS-TTS) that answers on the same address as MaryTTS.
title Turkmen voice for OptiKey
"%~dp0..\turkmen-voice-server.exe"
