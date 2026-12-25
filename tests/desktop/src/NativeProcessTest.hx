package;

#if (air || (haxe4 && !flash && sys))
import openfl.Lib;
import openfl.desktop.NativeProcess;
import openfl.desktop.NativeProcessStartupInfo;
import openfl.errors.Error;
import openfl.events.Event;
import openfl.events.NativeProcessExitEvent;
import openfl.events.ProgressEvent;
import openfl.filesystem.File;
import utest.Assert;
import utest.Async;
import utest.Test;
#if !flash
import haxe.io.BytesOutput;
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
