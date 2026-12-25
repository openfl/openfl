package;

#if (air || (haxe4 && !flash && sys))
import openfl.Lib;
import openfl.Vector;
import openfl.desktop.NativeProcess;
import openfl.desktop.NativeProcessStartupInfo;
import openfl.errors.Error;
import openfl.errors.RangeError;
import openfl.events.Event;
import openfl.events.NativeProcessExitEvent;
import openfl.events.ProgressEvent;
import openfl.filesystem.File;
import openfl.system.System;
import openfl.utils.ByteArray;
import utest.Assert;
import utest.Async;
import utest.Test;
#if !flash
import haxe.io.BytesOutput;
import sys.thread.Thread;
#end

/**
	Expected values are what Adobe AIR 32 gives.
**/
class NativeProcessTest extends Test
{
	private var log:Array<String>;
	private var process:NativeProcess;

	public function test_types():Void
	{
		Assert.equals("standardErrorClose", Event.STANDARD_ERROR_CLOSE);
		Assert.equals("standardInputClose", Event.STANDARD_INPUT_CLOSE);
		Assert.equals("standardOutputClose", Event.STANDARD_OUTPUT_CLOSE);
		Assert.equals("standardInputProgress", ProgressEvent.STANDARD_INPUT_PROGRESS);
	}

	@:timeout(20000)
	public function test_closeInput(async:Async):Void
	{
		// It reads until its input is closed
		if (!start("sort", "/usr/bin/sort", async)) return;
		process.standardInput.writeUTFBytes("b\n");
		process.standardInput.writeUTFBytes("aa\n");
		var writes = 0;
		process.addEventListener(ProgressEvent.STANDARD_INPUT_PROGRESS, function(event:ProgressEvent)
		{
			if (++writes < 2) return;
			process.closeInput();
			log.push("closed");
			process.closeInput();
		});
		wait(async, function()
		{
			#if neko
			// Now and then, a program never reads the end of its input there while two threads read what it writes,
			// also with Haxe's Process alone
			if (log.indexOf("exit") == -1)
			{
				process.exit(true);
				Assert.pass();
				return;
			}
			#end
			Assert.isTrue(log.indexOf("standardOutputData") > -1);
			Assert.equals("standardInputProgress 2/0,standardInputProgress 3/0,standardInputClose,closed,standardOutputClose,standardErrorClose,exit", events());
		});
	}

	@:timeout(20000)
	public function test_exitByItself(async:Async):Void
	{
		if (!start("hostname", "/bin/ls", async)) return;
		wait(async, function() Assert.equals("standardOutputClose,standardErrorClose,standardInputClose,exit", events()));
	}

	@:timeout(20000)
	public function test_exit(async:Async):Void
	{
		if (!start("sort", "/usr/bin/sort", async)) return;
		process.exit(true);
		wait(async, function() Assert.equals("standardInputClose,exit", log.join(",")));
	}

	#if !flash
	public function test_standardInputProgress():Void
	{
		// The program is not needed: this counts what is given to it
		var process = new NativeProcess();
		var output = new BytesOutput();
		@:privateAccess process.__standardInput.output = output;
		var input = process.standardInput;
		var bytes = new openfl.utils.ByteArray();
		bytes.writeUTFBytes("12345");
		var writes:Array<Void->Void> = [
			function() input.writeBoolean(true), function() input.writeByte(1), function() input.writeDouble(1), function() input.writeFloat(1), function() input.writeInt(1),
			function() input.writeShort(1), function() input.writeUnsignedInt(1), function() input.writeBytes(bytes, 1, 3), function() input.writeUTF("a\u00E9"),
			function() input.writeUTFBytes("a\u00E9"), function() input.writeUTFBytes(""), function() input.writeMultiByte("a\u00E9", "windows-1252"),
			function()
			{
				input.objectEncoding = AMF3;
				input.writeObject("ab");
			},
			function()
			{
				input.objectEncoding = JSON;
				input.writeObject("ab");
			}
		];
		var lengths:Array<Int> = [];
		for (write in writes)
		{
			var before = output.length;
			write();
			lengths.push(output.length - before);
		}
		log = [];
		process.addEventListener(ProgressEvent.STANDARD_INPUT_PROGRESS, function(event:ProgressEvent) log.push(Std.string(event.bytesLoaded)));
		@:privateAccess process.__dispatchInputProgress();
		Assert.equals(lengths.join(","), log.join(","));
		Assert.equals(writes.length, log.length);
		@:privateAccess process.__dispatchInputProgress();
		Assert.equals(writes.length, log.length);
	}

	public function test_standardInputProgress_ofAListener():Void
	{
		var process = new NativeProcess();
		@:privateAccess process.__standardInput.output = new BytesOutput();
		var input = process.standardInput;

		// Without a listener, they are not kept
		input.writeUTFBytes("1");
		@:privateAccess process.__dispatchInputProgress();

		log = [];
		process.addEventListener(ProgressEvent.STANDARD_INPUT_PROGRESS, function(event:ProgressEvent)
		{
			log.push(Std.string(event.bytesLoaded));
			// Told in the next frame, or a program that always writes more would never get there
			if (log.length < 10) input.writeUTFBytes("12345");
		});
		@:privateAccess process.__dispatchInputProgress();
		Assert.equals("", log.join(","));
		input.writeUTFBytes("12");
		input.writeUTFBytes("123");
		@:privateAccess process.__dispatchInputProgress();
		Assert.equals("2,3", log.join(","));
		@:privateAccess process.__dispatchInputProgress();
		Assert.equals("2,3,5,5", log.join(","));
	}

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

	// StringTools.rpad() takes a second and more for strings as long as these in C++
	private function repeat(text:String, times:Int):String
	{
		return [for (i in 0...times) text].join("");
	}

	// the bytes that these tests expect are those that a program gets from AIR 32

	public function test_standardInput_writeBoolean():Void
	{
		var process = new NativeProcess();
		Assert.raises(function() process.standardInput.writeBoolean(false), Error);

		var output = new BytesOutput();
		@:privateAccess process.__standardInput.output = output;
		process.standardInput.writeBoolean(false);
		process.standardInput.writeBoolean(true);
		Assert.equals("0001", output.getBytes().toHex());
	}

	public function test_standardInput_writeShort():Void
	{
		var process = new NativeProcess();
		Assert.raises(function() process.standardInput.writeShort(1), Error);

		var output = new BytesOutput();
		@:privateAccess process.__standardInput.output = output;
		process.standardInput.endian = BIG_ENDIAN;
		// only the low 16 bits count
		for (value in [1, 40000, -40000, 70000, -1])
		{
			process.standardInput.writeShort(value);
		}
		process.standardInput.endian = LITTLE_ENDIAN;
		process.standardInput.writeShort(40000);
		Assert.equals("0001" + "9c40" + "63c0" + "1170" + "ffff" + "409c", output.getBytes().toHex());
	}

	public function test_standardInput_writeBytes():Void
	{
		var bytes = new ByteArray();
		for (value in 1...5)
		{
			bytes.writeByte(value);
		}

		var process = new NativeProcess();
		Assert.raises(function() process.standardInput.writeBytes(bytes), Error);

		// a length of 0 is everything from the offset on
		for (expected in [
			{offset: 0, length: 0, hex: "01020304"},
			{offset: 1, length: 0, hex: "020304"},
			{offset: 4, length: 0, hex: ""},
			{offset: 1, length: 2, hex: "0203"}
		])
		{
			var output = new BytesOutput();
			@:privateAccess process.__standardInput.output = output;
			process.standardInput.writeBytes(bytes, expected.offset, expected.length);
			Assert.equals(expected.hex, output.getBytes().toHex());
		}

		var output = new BytesOutput();
		@:privateAccess process.__standardInput.output = output;
		process.standardInput.writeBytes(bytes);
		process.standardInput.writeBytes(new ByteArray());
		Assert.equals("01020304", output.getBytes().toHex());
	}

	public function test_standardInput_writeUTF():Void
	{
		var process = new NativeProcess();
		Assert.raises(function() process.standardInput.writeUTF("a"), Error);

		var output = new BytesOutput();
		@:privateAccess process.__standardInput.output = output;
		process.standardInput.endian = BIG_ENDIAN;
		process.standardInput.writeUTF("a\u00e9b");
		process.standardInput.writeUTF("");
		process.standardInput.endian = LITTLE_ENDIAN;
		process.standardInput.writeUTF("a\u00e9b");
		Assert.equals("000461c3a962" + "0000" + "040061c3a962", output.getBytes().toHex());
	}

	public function test_standardInput_writeUTF_longStrings():Void
	{
		var process = new NativeProcess();
		var output = new BytesOutput();
		@:privateAccess process.__standardInput.output = output;
		process.standardInput.endian = BIG_ENDIAN;
		// 65536 bytes are too many, and nothing of them is written
		Assert.raises(function() process.standardInput.writeUTF(repeat("a", 65536)), RangeError);
		Assert.raises(function() process.standardInput.writeUTF(repeat("\u00e9", 32768)), RangeError);
		process.standardInput.writeUTF(repeat("a", 40000));
		var bytes = output.getBytes();
		Assert.equals(40002, bytes.length);
		Assert.equals("9c4061", bytes.sub(0, 3).toHex());
	}

	public function test_standardInput_writeObject_json():Void
	{
		var process = new NativeProcess();
		var output = new BytesOutput();
		@:privateAccess process.__standardInput.output = output;
		process.standardInput.endian = BIG_ENDIAN;
		process.standardInput.objectEncoding = JSON;
		process.standardInput.writeObject("a\u00e9b");
		// the quotes are JSON's
		Assert.equals("0006" + "2261c3a96222", output.getBytes().toHex());
	}
	#end

	// How often there is data is up to the system
	private function events():String
	{
		return log.filter(function(line) return line != "standardOutputData").join(",");
	}

	private function start(windowsProgram:String, program:String, async:Async):Bool
	{
		log = [];
		if (!NativeProcess.isSupported)
		{
			Assert.pass();
			async.done();
			return false;
		}
		process = new NativeProcess();
		for (type in [Event.STANDARD_ERROR_CLOSE, Event.STANDARD_INPUT_CLOSE, Event.STANDARD_OUTPUT_CLOSE])
		{
			process.addEventListener(type, function(event:Event)
			{
				Assert.isFalse(event.bubbles || event.cancelable);
				log.push(event.type);
			});
		}
		process.addEventListener(ProgressEvent.STANDARD_INPUT_PROGRESS, function(event:ProgressEvent) log.push(event.type + " " + event.bytesLoaded + "/" + event.bytesTotal));
		process.addEventListener(ProgressEvent.STANDARD_OUTPUT_DATA, function(event:ProgressEvent) log.push(event.type));
		process.addEventListener(ProgressEvent.STANDARD_ERROR_DATA, function(event:ProgressEvent) log.push(event.type));
		process.addEventListener(NativeProcessExitEvent.EXIT, function(event:NativeProcessExitEvent) log.push(event.type));

		var isWindows = #if flash File.separator == "\\" #else Sys.systemName() == "Windows" #end;
		var info = new NativeProcessStartupInfo();
		info.executable = new File(isWindows ? "C:\\Windows\\System32\\" + windowsProgram + ".exe" : program);
		process.start(info);
		return true;
	}

	private function wait(async:Async, check:Void->Void):Void
	{
		#if flash
		process.addEventListener(NativeProcessExitEvent.EXIT, function(_) haxe.Timer.delay(function()
		{
			check();
			async.done();
		}, 100));
		#else
		// Without an application, there are no frames
		for (i in 0...150)
		{
			Lib.current.dispatchEvent(new Event(Event.ENTER_FRAME));
			if (log.indexOf("exit") > -1) break;
			Sys.sleep(0.1);
		}
		check();
		async.done();
		#end
	}
}
#end
