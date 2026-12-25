package;

#if (haxe4 && !flash && sys)
import haxe.io.BytesOutput;
import openfl.Lib;
import openfl.Vector;
import openfl.desktop.NativeProcess;
import openfl.desktop.NativeProcessStartupInfo;
import openfl.errors.Error;
import openfl.events.Event;
import openfl.events.NativeProcessExitEvent;
import openfl.events.ProgressEvent;
import openfl.filesystem.File;
import openfl.system.System;
import sys.thread.Thread;
import utest.Assert;
import utest.Test;

class NativeProcessTest extends Test
{
	private var standardOutput:String;
	private var standardError:String;
	private var exitCode:Null<Float>;

	private function startProgram(executable:String, arguments:Array<String>):NativeProcess
	{
		standardOutput = "";
		standardError = "";
		exitCode = null;

		var info = new NativeProcessStartupInfo();
		info.executable = new File(executable);
		info.arguments = Vector.ofArray(arguments);

		var process = new NativeProcess();
		process.addEventListener(ProgressEvent.STANDARD_OUTPUT_DATA, function(event:ProgressEvent):Void
		{
			standardOutput += process.standardOutput.readUTFBytes(process.standardOutput.bytesAvailable);
		});
		process.addEventListener(ProgressEvent.STANDARD_ERROR_DATA, function(event:ProgressEvent):Void
		{
			standardError += process.standardError.readUTFBytes(process.standardError.bytesAvailable);
		});
		process.addEventListener(NativeProcessExitEvent.EXIT, function(event:NativeProcessExitEvent):Void
		{
			exitCode = event.exitCode;
		});
		process.start(info);
		return process;
	}

	// a process dispatches its events at every frame, and there are none while a test runs
	private function waitForExit():Void
	{
		var end = Sys.time() + 30;
		while (exitCode == null && Sys.time() < end)
		{
			Sys.sleep(0.01);
			Lib.current.dispatchEvent(new Event(Event.ENTER_FRAME));
		}
	}

	private function splitLines(text:String):Array<String>
	{
		return StringTools.trim(StringTools.replace(text, "\r", "")).split("\n");
	}

	private function system32(name:String):String
	{
		return Sys.getEnv("SystemRoot") + "\\System32\\" + name;
	}

	public function test_garbageCollection_whileProcessIsSilent():Void
	{
		// it writes nothing before its input is closed
		var process = startProgram(Sys.systemName() == "Windows" ? system32("sort.exe") : "/usr/bin/sort", []);
		process.standardInput.writeUTFBytes("second line\n");
		// by then, threads are waiting for its output
		Sys.sleep(0.2);
		System.gc();
		process.standardInput.writeUTFBytes("first line\n");
		process.closeInput();
		waitForExit();

		Assert.equals("first line,second line", splitLines(standardOutput).join(","));
		Assert.equals("", standardError);
		Assert.equals(0, exitCode);
	}

	public function test_garbageCollection_whileProcessDoesNotRead():Void
	{
		// it writes more to its standard error than the pipe holds, and reads its input when all of that was read
		var process:NativeProcess;
		var count:Int;
		if (Sys.systemName() == "Windows")
		{
			count = 120;
			process = startProgram(system32("WindowsPowerShell\\v1.0\\powershell.exe"), [
				"-NoProfile",
				"-Command",
				"1.." + count + " | ForEach-Object { [Console]::Error.WriteLine('0123456789012345678901234567890123456789') }; [Console]::Out.Write([Console]::In.ReadToEnd())"
			]);
		}
		else
		{
			count = 2000;
			process = startProgram("/bin/sh", [
				"-c",
				"i=0; while [ $i -lt " + count + " ]; do echo 0123456789012345678901234567890123456789 >&2; i=$((i+1)); done; cat"
			]);
		}

		Thread.create(function():Void
		{
			Sys.sleep(0.3);
			System.gc();
		});
		// this too is more than the pipe holds
		process.standardInput.writeUTFBytes([for (i in 0...count) "9876543210987654321098765432109876543210\n"].join(""));
		process.closeInput();
		waitForExit();

		Assert.equals(count, splitLines(standardError).length);
		Assert.equals(count, splitLines(standardOutput).length);
		Assert.equals(0, exitCode);
	}

	public function test_standardInput_writeMultiByte():Void
	{
		var process = new NativeProcess();
		Assert.raises(function() process.standardInput.writeMultiByte("a", "us-ascii"), Error);

		// what a program that runs would get
		var output = new BytesOutput();
		@:privateAccess process.__standardInput.output = output;
		process.standardInput.writeMultiByte("aé", "windows-1252");
		process.standardInput.writeMultiByte("", "windows-1252");
		process.standardInput.writeMultiByte("é", "utf-8");
		process.standardInput.writeMultiByte("é", "unicode");
		Assert.equals("61e9c3a9e900", output.getBytes().toHex());
	}
}
#end
