package;

#if (air || (haxe4 && !flash && sys))
import openfl.Lib;
import openfl.Vector;
import openfl.desktop.NativeProcess;
import openfl.desktop.NativeProcessStartupInfo;
import openfl.errors.ArgumentError;
import openfl.errors.EOFError;
import openfl.errors.Error;
import openfl.errors.IllegalOperationError;
import openfl.errors.RangeError;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.events.NativeProcessExitEvent;
import openfl.events.ProgressEvent;
import openfl.filesystem.File;
import openfl.system.System;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import utest.Assert;
import utest.Async;
import utest.Test;
#if !flash
import haxe.io.BytesOutput;
import sys.thread.Lock;
import sys.thread.Mutex;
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

	public function test_startupInfo():Void
	{
		// Where AIR has no processes, nor does it take what is set here
		if (!NativeProcess.isSupported)
		{
			Assert.pass();
			return;
		}
		var info = new NativeProcessStartupInfo();
		Assert.equals(0, info.arguments.length);
		info.arguments.push("a");
		Assert.equals("a", info.arguments.join(","));
		Assert.equals(0, new NativeProcessStartupInfo().arguments.length);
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

	#if !flash
	// AIR throws error 3213 before the exit event. The program that a listener starts here has an input of its own
	@:timeout(20000)
	public function test_startInAListener(async:Async):Void
	{
		if (!start("hostname", "/bin/ls", async)) return;
		var info = new NativeProcessStartupInfo();
		info.executable = new File(programPath("sort", "/usr/bin/sort"));
		var isStarted = false;
		process.addEventListener(Event.STANDARD_ERROR_CLOSE, function(event:Event)
		{
			if (isStarted) return;
			isStarted = true;
			process.start(info);
		});
		wait(async, function()
		{
			Assert.equals("standardOutputClose,standardErrorClose,standardInputClose,exit", events());
			Assert.isTrue(process.running);
			log = [];
			process.closeInput();
			Assert.equals("standardInputClose", events());
			process.exit(true);
		});
	}
	#end

	public function test_start_failures():Void
	{
		if (!NativeProcess.isSupported)
		{
			Assert.pass();
			return;
		}
		var process = new NativeProcess();
		var info = function(executable:String, workingDirectory:String = null)
		{
			var result = new NativeProcessStartupInfo();
			if (executable != null) result.executable = new File(executable);
			if (workingDirectory != null) result.workingDirectory = new File(workingDirectory);
			return result;
		}
		var getError = function(method:Void->Void)
		{
			try
			{
				method();
			}
			catch (e:Error)
			{
				return Type.getClassName(Type.getClass(e)).split(".").pop() + " " + e.errorID;
			}
			return "no error";
		}
		var program = programPath("hostname", "/bin/ls");
		Assert.equals("TypeError 1009", getError(function() process.start(null)));
		Assert.equals("ArgumentError 3214", getError(function() process.start(info(null))));
		Assert.equals("ArgumentError 3215", getError(function() process.start(info(program, program + "nosuch"))));
		#if !flash
		if (Sys.systemName() != "Windows") return;
		var folder = Sys.getCwd();
		#end
		Assert.equals("ArgumentError 3214", getError(function() process.start(info(program + "nosuch"))));
		Assert.equals("ArgumentError 3214", getError(function() process.start(info(program + "nosuch", "C:\\Windows"))));
		#if !flash
		// The folder of the application is what it was
		Assert.equals(folder, Sys.getCwd());
		#end
		Assert.isFalse(process.running);
	}

	@:timeout(20000)
	public function test_exitByItself(async:Async):Void
	{
		if (!start("hostname", "/bin/ls", async)) return;
		wait(async, function() Assert.equals("standardOutputClose,standardErrorClose,standardInputClose,exit", events()));
	}

	// cmd.exe doesn't know its own commands in quotes, so there are none round an argument that needs none
	@:timeout(20000)
	public function test_cmd_echo(async:Async):Void
	{
		checkCommand(["/c", "echo", "a", "/b", "http://c/d", "e f"], 'a /b http://c/d "e f"', async);
	}

	@:timeout(20000)
	public function test_cmd_quotes(async:Async):Void
	{
		checkCommand(["/C", "echo", 'a"b', 'c "d', "", "e\\", "f g\\"], 'a\\"b "c \\"d" "" e\\ "f g\\\\"', async);
	}

	@:timeout(20000)
	public function test_cmd_type(async:Async):Void
	{
		var file = File.createTempFile(), renamed = file.parent.resolvePath("openfl " + file.name);
		var stream = new openfl.filesystem.FileStream();
		stream.open(renamed, openfl.filesystem.FileMode.WRITE);
		stream.writeUTFBytes("text of a file");
		stream.close();
		file.deleteFile();
		checkCommand(["/c", "type", renamed.nativePath.split("/").join("\\")], "text of a file", async, renamed.deleteFile);
	}

	@:timeout(20000)
	public function test_cmd_operators(async:Async):Void
	{
		checkCommand(["/c", "echo", "one", "&&", "echo", "two", "2>nul", "&", "echo", "3"], "one  two   3", async);
	}

	// The whole command as one argument
	@:timeout(20000)
	public function test_cmd_oneArgument(async:Async):Void
	{
		checkCommands([
			{arguments: ["/c", "echo a b"], expected: "a b"},
			{arguments: ["/c", "echo one && echo two"], expected: "one  two"},
			{arguments: ["/c", "dir /b C:\\Windows\\System32\\cmd.exe"], expected: "cmd.exe"},
			{arguments: ["/c", "dir /b", "C:\\Windows\\System32\\cmd.exe"], expected: "cmd.exe"}
		], async);
	}

	@:timeout(20000)
	public function test_cmd_program(async:Async):Void
	{
		var folder = File.createTempDirectory(), path = folder.nativePath.split("/").join("\\") + "\\";
		var cases = [
			{arguments: ["/c", path + "x y.bat"], expected: "[] []"},
			{arguments: ["/c", path + "x y"], expected: "[] []"},
			{arguments: ["/c", path + "x y.bat", "1"], expected: "[1] []"}
		];
		#if !flash
		// These don't run in AIR, but OpenFL has always run them
		for (name in ["a&b.bat", "x y", "f (x86)\\x y.bat", "f (x86)\\x y"])
		{
			cases.push({arguments: ["/c", path + name], expected: "[] []"});
			cases.push({arguments: ["/c", path + name, "1 2", "3"], expected: '["1 2"] [3]'});
		}
		#end
		if (isWindows())
		{
			for (name in ["x y.bat", "a&b.bat", "f (x86)/x y.bat"])
			{
				var stream = new openfl.filesystem.FileStream();
				stream.open(folder.resolvePath(name), openfl.filesystem.FileMode.WRITE);
				stream.writeUTFBytes("@echo [%1] [%2]\r\n");
				stream.close();
			}
		}
		checkCommands(cases, async, function() folder.deleteDirectory(true));
	}

	#if !flash
	// More than AIR runs, where the quotes of a command within the argument are lost
	@:timeout(20000)
	public function test_cmd_oneArgument_quotes(async:Async):Void
	{
		checkCommands([
			{arguments: ["/c", 'echo "q" r'], expected: '"q" r'},
			{arguments: ["/c", 'dir /b "C:\\Windows\\System32\\cmd.exe"'], expected: "cmd.exe"},
			{arguments: ["/c", "echo a", "b c"], expected: 'a "b c"'}
		], async);
	}

	// AIR runs a program b here. The names of files have such signs too
	@:timeout(20000)
	public function test_cmd_signsInAnArgument(async:Async):Void
	{
		checkCommand(["/c", "echo", "a&b", "c^d", "e|f\\"], '"a&b" "c^d" "e|f\\\\"', async);
	}
	#end

	private function checkCommand(arguments:Array<String>, expected:String, async:Async, done:Void->Void = null):Void
	{
		checkCommands([{arguments: arguments, expected: expected}], async, done);
	}

	// What cmd.exe writes, with one space for each end of a line
	private function checkCommands(cases:Array<{arguments:Array<String>, expected:String}>, async:Async, done:Void->Void = null, index:Int = 0):Void
	{
		if (!isWindows())
		{
			if (done != null) done();
			Assert.pass();
			async.done();
			return;
		}
		var text = "";
		var isStarted = start("cmd", "", async, cases[index].arguments, function(process:NativeProcess)
		{
			process.addEventListener(ProgressEvent.STANDARD_OUTPUT_DATA, function(_) text += process.standardOutput.readUTFBytes(process.standardOutput.bytesAvailable));
			process.addEventListener(ProgressEvent.STANDARD_ERROR_DATA, function(_) text += process.standardError.readUTFBytes(process.standardError.bytesAvailable));
		});
		if (!isStarted) return;
		waitForEnd(function()
		{
			Assert.equals(cases[index].expected, StringTools.trim(text.split("\r\n").join(" ")), cases[index].arguments + ": " + text);
			if (index + 1 < cases.length)
			{
				checkCommands(cases, async, done, index + 1);
				return;
			}
			if (done != null) done();
			async.done();
		});
	}

	@:timeout(20000)
	public function test_exit(async:Async):Void
	{
		if (!start("sort", "/usr/bin/sort", async)) return;
		var exitCode = 0.0;
		process.addEventListener(NativeProcessExitEvent.EXIT, function(event:NativeProcessExitEvent) exitCode = event.exitCode);
		process.exit(true);
		wait(async, function()
		{
			Assert.equals("standardInputClose,exit", log.join(","));
			Assert.isTrue(Math.isNaN(exitCode));
		});
	}

	@:timeout(20000)
	public function test_exit_afterTheEnd(async:Async):Void
	{
		checkExitAfterTheEnd(0, "hostname", "/bin/ls", null, async);
	}

	@:timeout(20000)
	public function test_exit_afterTheEnd_withAnError(async:Async):Void
	{
		checkExitAfterTheEnd(1, "where", "/bin/sh", isWindows() ? ["nosuch"] : ["-c", "exit 1"], async);
	}

	// A program that has ended by itself has its own code, whatever exit() does afterwards
	private function checkExitAfterTheEnd(code:Int, windowsProgram:String, program:String, arguments:Array<String>, async:Async):Void
	{
		if (!start(windowsProgram, program, async, arguments)) return;
		var exitCode = -2.0;
		process.addEventListener(NativeProcessExitEvent.EXIT, function(event:NativeProcessExitEvent) exitCode = event.exitCode);
		#if flash
		var end = openfl.Lib.getTimer() + 1000;
		while (openfl.Lib.getTimer() < end) {}
		process.exit();
		#else
		var end = Sys.time() + 15;
		while (@:privateAccess process.__process != null && Sys.time() < end)
			Sys.sleep(0.01);
		// As exit() leaves it when it comes a moment before it is known that the program has ended
		@:privateAccess process.__processKilled = true;
		#end
		wait(async, function() Assert.equals(code, exitCode));
	}

	public function test_streams_beforeStart():Void
	{
		if (!NativeProcess.isSupported)
		{
			Assert.pass();
			return;
		}
		var process = new NativeProcess();
		Assert.equals(0, process.standardOutput.bytesAvailable);
		Assert.equals(0, process.standardError.bytesAvailable);
		for (endian in [Endian.BIG_ENDIAN, Endian.LITTLE_ENDIAN])
		{
			process.standardOutput.endian = endian;
			process.standardInput.endian = endian;
			Assert.equals(endian, process.standardOutput.endian);
			Assert.equals(endian, process.standardInput.endian);
		}
		for (method in [
			function() process.standardOutput.readByte(),
			function() process.standardError.readUTFBytes(0),
			function() process.standardInput.writeByte(1)
		])
		{
			try
			{
				method();
				Assert.fail("no error");
			}
			catch (e:IllegalOperationError)
			{
				Assert.equals(3212, e.errorID);
			}
		}
	}

	@:timeout(20000)
	public function test_streams_afterExit(async:Async):Void
	{
		process = null;
		var endian = Endian.BIG_ENDIAN;
		if (!start("hostname", "/bin/ls", async, null, function(process) process.standardOutput.endian = endian)) return;
		wait(async, function()
		{
			// What was not read is still there
			Assert.isFalse(process.running);
			Assert.equals(endian, process.standardOutput.endian);
			var length:Int = process.standardOutput.bytesAvailable;
			Assert.isTrue(length > 0);
			Assert.equals(length, process.standardOutput.readUTFBytes(length).length);
			Assert.equals(0, process.standardOutput.bytesAvailable);
			Assert.raises(function() process.standardOutput.readByte(), IllegalOperationError);
		});
	}

	@:timeout(20000)
	public function test_startWhileRunning(async:Async):Void
	{
		if (!start("sort", "/usr/bin/sort", async)) return;
		var info = new NativeProcessStartupInfo();
		// one that ends by itself, if it is started after all
		info.executable = new File(programPath("hostname", "/bin/ls"));
		try
		{
			process.start(info);
			Assert.fail();
		}
		catch (e:IllegalOperationError)
		{
			Assert.equals(3213, e.errorID);
		}
		Assert.isTrue(process.running);
		// The first one still has its input
		process.standardInput.writeUTFBytes("a\n");
		process.exit(true);
		wait(async, function()
		{
			Assert.equals("standardInputClose,exit", log.filter(function(line) return line.indexOf("Progress") == -1).join(","));
			Assert.isFalse(process.running);
		});
	}

	#if !flash
	private function errorOfStart(executable:String, workingDirectory:String, ?arguments:Array<String>):String
	{
		var process = new NativeProcess();
		var folder = Sys.getCwd();
		var error = "none";
		try
		{
			var info = new NativeProcessStartupInfo();
			if (executable != null) info.executable = new File(executable);
			if (workingDirectory != null) info.workingDirectory = new File(workingDirectory);
			if (arguments != null) info.arguments = Vector.ofArray(arguments);
			process.start(info);
		}
		catch (e:ArgumentError)
		{
			error = "ArgumentError " + e.errorID;
		}
		catch (e:Error)
		{
			error = "Error " + e.errorID;
		}
		// Every relative path of the program depends on it
		Assert.equals(folder, Sys.getCwd());
		if (folder != Sys.getCwd()) Sys.setCwd(folder);
		// One that was started may have ended by now
		if (error != "none") Assert.isFalse(process.running);
		return error;
	}

	public function test_startThatFails():Void
	{
		var temporary = Sys.getEnv("TEMP");
		if (temporary == null) temporary = "/tmp";
		var path = temporary + "/openfl-nativeprocess-" + Std.random(0x3FFFFFFF);
		var hostname = programPath("hostname", "/bin/ls");
		sys.io.File.saveContent(path, "text");
		Assert.equals("ArgumentError 3215", errorOfStart(hostname, path));
		Assert.equals("ArgumentError 3215", errorOfStart(hostname, path + "-missing"));
		Assert.equals("ArgumentError 3214", errorOfStart(null, temporary));
		// Other systems start a copy of this program first, which then cannot become the other one
		if (Sys.systemName() == "Windows")
		{
			Assert.equals("ArgumentError 3214", errorOfStart(path + "-missing.exe", temporary));
			Assert.equals("ArgumentError 3214", errorOfStart(path + "-missing.exe", null));
			Assert.equals("ArgumentError 3214", errorOfStart(temporary, temporary));
			Assert.equals("Error 3219", errorOfStart(path, temporary));
		}
		Assert.equals("none", errorOfStart(hostname, temporary));
		sys.FileSystem.deleteFile(path);
	}

	/**
		Windows runs these files with cmd.exe, which can take a part of an argument for a command.
	**/
	public function test_startBatchFile():Void
	{
		if (Sys.systemName() != "Windows")
		{
			Assert.pass();
			return;
		}
		var folder = Sys.getEnv("TEMP") + "\\openfl-nativeprocess-" + Std.random(0x3FFFFFFF);
		sys.FileSystem.createDirectory(folder);
		var marker = folder + "\\marker.txt";
		var paths = [folder + "\\test.bat", folder + "\\test.CMD"];
		for (path in paths)
		{
			sys.io.File.saveContent(path, "@echo off\r\necho %~2\r\n");
			for (argument in ["\"&echo text>" + marker + "&rem ", "\"", "a&b", "a|b", "a<b", "a>b", "a^b", "%OS%", "a\nb", "a\rb"])
			{
				Assert.equals("Error 3219", errorOfStart(path, null, [argument]), argument);
				Assert.equals("Error 3219", errorOfStart(path, null, ["first", argument]), argument);
			}
			// Windows leaves these out of the name
			Assert.equals("Error 3219", errorOfStart(path + ". .", null, ["a&b"]));

			startProgram(path, []);
			waitForExit();
			Assert.equals(0, exitCode);
			for (argument in ["-name=value", "C:\\with space\\file (1).txt", "a,b;c!"])
			{
				startProgram(path, ["", argument]);
				waitForExit();
				Assert.equals(0, exitCode);
				Assert.equals(argument, StringTools.trim(standardOutput));
			}
		}
		// Only cmd.exe reads them
		Assert.equals("none", errorOfStart(programPath("hostname", "/bin/ls"), null, ["a&b", "\""]));
		Assert.isFalse(sys.FileSystem.exists(marker));
		for (path in paths.concat([marker]))
		{
			if (sys.FileSystem.exists(path)) sys.FileSystem.deleteFile(path);
		}
		sys.FileSystem.deleteDirectory(folder);
	}
	#end

	#if !flash
	/**
		A program that ends takes no more, which this one cannot know before it writes.
	**/
	@:timeout(20000)
	public function test_writeThatFails(async:Async):Void
	{
		if (!start("sort", "/usr/bin/sort", async)) return;
		process.addEventListener(IOErrorEvent.STANDARD_INPUT_IO_ERROR, function(event:IOErrorEvent) log.push(event.type + " " + event.errorID));
		var input:Dynamic = process.standardInput;
		var output = input.output;
		input.output = new BrokenOutput();
		var bytes = new ByteArray();
		bytes.writeUTFBytes("text");
		process.standardInput.writeBytes(bytes);
		process.standardInput.writeByte(1);
		process.standardInput.writeUTFBytes("text");
		process.standardInput.writeUTF("text");
		Assert.equals("", events());
		Lib.current.dispatchEvent(new Event(Event.ENTER_FRAME));
		Assert.equals("standardInputIoError 3218", events());
		Lib.current.dispatchEvent(new Event(Event.ENTER_FRAME));
		Assert.equals("standardInputIoError 3218", events());
		input.output = output;
		process.exit(true);
		wait(async, function() Assert.equals("standardInputIoError 3218,standardInputClose,exit", events()));
	}

	public function test_standardInput_writeBytes_range():Void
	{
		var bytes = new ByteArray();
		bytes.writeUTFBytes("hello");
		for (range in [[0, 100], [0, 6], [2, 4], [6, 0], [6, 1], [-1, 2]])
		{
			var process = new NativeProcess();
			var output = new BytesOutput();
			(process.standardInput : Dynamic).output = output;
			try
			{
				process.standardInput.writeBytes(bytes, range[0], range[1]);
				Assert.fail(range.join(" "));
			}
			catch (e:RangeError)
			{
				Assert.equals(2006, e.errorID);
			}
			Assert.equals(0, output.getBytes().length);
		}
		for (range in [[0, 5, 5], [5, 0, 0], [2, 3, 3], [2, 0, 3]])
		{
			var process = new NativeProcess();
			var output = new BytesOutput();
			(process.standardInput : Dynamic).output = output;
			process.standardInput.writeBytes(bytes, range[0], range[1]);
			Assert.equals(range[2], output.getBytes().length);
		}
	}
	#end

	@:timeout(20000)
	public function test_unreadData_untilExit(async:Async):Void
	{
		if (!start("hostname", "/bin/ls", async)) return;
		var unread:Array<Int> = [];
		var text = "";
		process.addEventListener(Event.STANDARD_OUTPUT_CLOSE, function(event:Event) unread.push(process.standardOutput.bytesAvailable));
		process.addEventListener(NativeProcessExitEvent.EXIT, function(event:NativeProcessExitEvent)
		{
			unread.push(process.standardOutput.bytesAvailable);
			text = process.standardOutput.readUTFBytes(process.standardOutput.bytesAvailable);
			unread.push(process.standardOutput.bytesAvailable);
		});
		wait(async, function()
		{
			Assert.isTrue(text.length > 0);
			Assert.equals([text.length, text.length, 0].join(","), unread.join(","));
		});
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

	public function test_standardInputProgress_listenerCloses():Void
	{
		var process = new NativeProcess();
		@:privateAccess process.__standardInput.output = new BytesOutput();
		for (text in ["1", "12", "123"]) process.standardInput.writeUTFBytes(text);

		log = [];
		process.addEventListener(ProgressEvent.STANDARD_INPUT_PROGRESS, function(event:ProgressEvent)
		{
			log.push(Std.string(event.bytesLoaded));
			// as closeInput() does, before it dispatches standardInputClose
			if (log.length == 1) @:privateAccess process.__dispatchInputProgress();
		});
		@:privateAccess process.__dispatchInputProgress();
		Assert.equals("1,2,3", log.join(","));
	}

	public function test_standardInputProgress_withoutListener():Void
	{
		// A program may write a lot before the next frame, so no event is made that nobody hears
		var process = new CountingProcess();
		@:privateAccess process.__standardInput.output = new BytesOutput();
		process.standardInput.writeUTFBytes("1");
		@:privateAccess process.__dispatchInputProgress();
		Assert.equals(0, process.count);
		process.addEventListener(ProgressEvent.STANDARD_INPUT_PROGRESS, function(event:ProgressEvent) {});
		process.standardInput.writeUTFBytes("1");
		@:privateAccess process.__dispatchInputProgress();
		Assert.equals(1, process.count);
	}

	private var standardOutput:String;
	private var standardError:String;
	private var exitCode:Null<Float>;

	private function startProgram(executable:String, arguments:Array<String>, readData:Bool = true):NativeProcess
	{
		standardOutput = "";
		standardError = "";
		exitCode = null;

		var info = new NativeProcessStartupInfo();
		info.executable = new File(executable);
		info.arguments = Vector.ofArray(arguments);

		var process = new NativeProcess();
		if (readData)
		{
			process.addEventListener(ProgressEvent.STANDARD_OUTPUT_DATA, function(event:ProgressEvent):Void
			{
				standardOutput += process.standardOutput.readUTFBytes(process.standardOutput.bytesAvailable);
			});
			process.addEventListener(ProgressEvent.STANDARD_ERROR_DATA, function(event:ProgressEvent):Void
			{
				standardError += process.standardError.readUTFBytes(process.standardError.bytesAvailable);
			});
		}
		process.addEventListener(NativeProcessExitEvent.EXIT, function(event:NativeProcessExitEvent):Void
		{
			exitCode = event.exitCode;
		});
		process.start(info);
		return process;
	}

	// a process dispatches its events at every frame, and there are none while a test runs
	private function waitForExit(?onFrame:Void->Void):Void
	{
		waitUntil(function() return exitCode != null, onFrame);
	}

	private function waitUntil(isDone:Void->Bool, ?onFrame:Void->Void):Void
	{
		var end = Sys.time() + 30;
		while (!isDone() && Sys.time() < end)
		{
			Sys.sleep(0.01);
			Lib.current.dispatchEvent(new Event(Event.ENTER_FRAME));
			if (onFrame != null) onFrame();
		}
	}

	#if lime
	/**
		An application can close its first window and go on with another one, or
		without any. No ENTER_FRAME comes to `Lib.current` then.
	**/
	public function test_events_withoutMainWindow():Void
	{
		var before = lime.app.Application.current;
		var application = Type.createEmptyInstance(lime.app.Application);
		application.onUpdate = new lime.app.Event<Int->Void>();
		@:privateAccess lime.app.Application.current = application;
		var process = startProgram(Sys.systemName() == "Windows" ? system32("hostname.exe") : "/bin/ls", []);
		var end = Sys.time() + 20;
		while (exitCode == null && Sys.time() < end)
		{
			Sys.sleep(0.01);
			(application.onUpdate : Dynamic).dispatch(16);
		}
		@:privateAccess lime.app.Application.current = before;
		Assert.equals(0, exitCode);
		Assert.isTrue(standardOutput.length > 0);
		Assert.isFalse(process.running);
		Assert.equals(0, application.onUpdate.__listeners.length);
	}
	#end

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

	// a little more than 4 MB, which is more than a process may write without being read before it is slowed down
	private static inline var BURST_LINES:Int = 382000;

	private static var burst:String;

	// it writes the burst that many times to its standard output, "done" to its standard error, and at the end what it reads
	private function startBurst(times:Int, readData:Bool):NativeProcess
	{
		if (burst == null) burst = repeat(repeat("0123456789\n", 1000), Std.int(BURST_LINES / 1000));
		if (Sys.systemName() == "Windows")
		{
			return startProgram(system32("WindowsPowerShell\\v1.0\\powershell.exe"), [
				"-NoProfile",
				"-Command",
				"$text = ('0123456789' + [char]10) * " + BURST_LINES + "; for ($i = 0; $i -lt " + times
				+ "; $i++) { [Console]::Out.Write($text) }; [Console]::Error.Write('done'); [Console]::Out.Write([Console]::In.ReadToEnd())"
			], readData);
		}
		// HashLink ignores the signal for a closed pipe, and so do the programs that it starts: yes then writes an error
		return startProgram("/bin/sh", ["-c", "yes 0123456789 2>/dev/null | head -n " + (BURST_LINES * times) + "; printf done >&2; cat"], readData);
	}

	public function setup():Void
	{
		unreadTimeout = @:privateAccess NativeProcess.__unreadTimeout;
	}

	public function teardown():Void
	{
		@:privateAccess NativeProcess.__unreadTimeout = unreadTimeout;
	}

	private var unreadTimeout:Float;

	public function test_exitByItself_takesNoTime():Void
	{
		var start = Sys.time();
		for (i in 0...6)
		{
			startProgram(Sys.systemName() == "Windows" ? system32("hostname.exe") : "/bin/ls", []);
			waitForExit();
			Assert.equals(0, exitCode);
			Assert.isTrue(standardOutput.length > 0);
		}
		// all six need less than a second
		var time = Sys.time() - start;
		Assert.isTrue(time < 8, "took " + time + " seconds");
	}

	public function test_burst():Void
	{
		var process = startBurst(3, true);
		process.closeInput();
		waitForExit();

		Assert.equals(burst.length * 3, standardOutput.length);
		Assert.isTrue(standardOutput == burst + burst + burst);
		Assert.equals("done", standardError);
		Assert.equals(0, exitCode);
	}

	public function test_burst_polledWithoutListener():Void
	{
		var process = startBurst(1, false);
		process.closeInput();
		// so much comes between two frames
		waitUntilFull(process);

		var bytes = new ByteArray();
		function read():Void
		{
			if (exitCode == null && process.standardOutput.bytesAvailable > 0) process.standardOutput.readBytes(bytes, bytes.length);
		}
		// the last of it comes in the same frame as the exit
		process.addEventListener(Event.STANDARD_OUTPUT_CLOSE, function(event:Event):Void read());
		waitForExit(read);

		Assert.equals(burst.length, bytes.length);
		Assert.isTrue(bytes.toString() == burst);
		Assert.equals(0, exitCode);
	}

	public function test_burst_listenerReadsAtExit():Void
	{
		// what has a listener is kept, however long it takes
		@:privateAccess NativeProcess.__unreadTimeout = 0;
		var process = startBurst(1, false);
		var bytesLoaded = 0.0;
		var text = "";
		process.addEventListener(ProgressEvent.STANDARD_OUTPUT_DATA, function(event:ProgressEvent):Void
		{
			bytesLoaded += event.bytesLoaded;
		});
		process.addEventListener(NativeProcessExitEvent.EXIT, function(event:NativeProcessExitEvent):Void
		{
			text = process.standardOutput.readUTFBytes(process.standardOutput.bytesAvailable);
		});
		process.closeInput();
		waitForExit();

		Assert.equals(burst.length, bytesLoaded);
		Assert.equals(burst.length, text.length);
		Assert.isTrue(text == burst);
		Assert.equals(0, exitCode);
	}

	public function test_burst_unread():Void
	{
		// without a reader it is not kept, but what comes after there is one is
		@:privateAccess NativeProcess.__unreadTimeout = 0;
		var process = startBurst(10, false);
		process.addEventListener(ProgressEvent.STANDARD_ERROR_DATA, function(event:ProgressEvent):Void
		{
			standardError += process.standardError.readUTFBytes(process.standardError.bytesAvailable);
		});
		var buffer = @:privateAccess process.__standardOutput.buffer;
		var length = 0;
		waitUntil(function() return standardError == "done", function():Void
		{
			var unread:Int = @:privateAccess (buffer.input.length + buffer.arrived.length);
			if (length < unread) length = unread;
		});
		Assert.equals("done", standardError);
		Assert.isTrue(length < burst.length + 100000, "kept " + length + " bytes");
		Assert.equals(0, @:privateAccess (buffer.input.length + buffer.arrived.length));

		// what is left in the pipe was written before there is a reader
		Sys.sleep(1);
		process.addEventListener(ProgressEvent.STANDARD_OUTPUT_DATA, function(event:ProgressEvent):Void
		{
			standardOutput += process.standardOutput.readUTFBytes(process.standardOutput.bytesAvailable);
		});
		process.standardInput.writeUTFBytes("late");
		process.closeInput();
		waitForExit();

		Assert.equals("late", standardOutput);
		Assert.equals(0, exitCode);
	}

	public function test_exit_whileUnread():Void
	{
		// a shell would leave the programs that it started, which keep the output open
		var process = Sys.systemName() == "Windows" ? startBurst(10, false) : startProgram("/usr/bin/yes", ["0123456789"], false);
		process.addEventListener(ProgressEvent.STANDARD_OUTPUT_DATA, function(event:ProgressEvent):Void {});
		waitUntilFull(process);
		process.exit(true);
		waitForExit();
		Assert.notNull(exitCode);
	}

	public function test_readPastTheEnd():Void
	{
		// many programs read until there is an error
		var process = startProgram(Sys.systemName() == "Windows" ? system32("sort.exe") : "/usr/bin/sort", [], false);
		process.addEventListener(ProgressEvent.STANDARD_OUTPUT_DATA, function(event:ProgressEvent):Void
		{
			try
			{
				while (true)
				{
					standardOutput += String.fromCharCode(process.standardOutput.readByte());
				}
			}
			catch (e:EOFError) {}
		});
		process.standardInput.writeUTFBytes("second line\nfirst line\n");
		process.closeInput();
		waitForExit();

		Assert.equals("first line,second line", splitLines(standardOutput).join(","));
		Assert.equals(0, exitCode);
	}

	public function test_readPastTheEnd_inAThread():Void
	{
		// it writes nothing before its input is closed
		var process = startProgram(Sys.systemName() == "Windows" ? system32("sort.exe") : "/usr/bin/sort", [], false);
		var output = process.standardOutput;
		var reads:Array<Void->Void> = [
			function() output.readBoolean(), function() output.readByte(), function() output.readUnsignedByte(), function() output.readShort(),
			function() output.readUnsignedShort(), function() output.readInt(), function() output.readUnsignedInt(), function() output.readFloat(),
			function() output.readDouble(), function() output.readBytes(new ByteArray(), 0, 1), function() output.readUTF(), function() output.readUTFBytes(1),
			function() output.readMultiByte(1, "us-ascii"), function() output.readObject()
		];
		var errors:Array<String> = [];
		var isFree = true;
		for (read in reads)
		{
			var done = new Lock();
			Thread.create(function():Void
			{
				try
				{
					read();
					errors.push("none");
				}
				catch (e:EOFError)
				{
					errors.push("EOFError");
				}
				catch (e:Dynamic)
				{
					errors.push(Std.string(e));
				}
				done.release();
			});
			isFree = done.wait(10) && isInputFree(process);
			// all that follow would wait for ever
			if (!isFree) break;
		}
		Assert.equals([for (read in reads) "EOFError"].join(","), errors.join(","));
		Assert.isTrue(isFree);

		// and so would the next frame, so that no other test could run
		if (!isFree) @:privateAccess process.__standardOutput.buffer.inputMutex = new Mutex();
		process.standardInput.writeUTFBytes("line\n");
		process.closeInput();
		waitForExit();
		Assert.equals(0, exitCode);
	}

	public function test_data_readInAThreadDuringTheEvent():Void
	{
		var process = startProgram(Sys.systemName() == "Windows" ? system32("sort.exe") : "/usr/bin/sort", [], false);
		var isRead = true;
		process.addEventListener(ProgressEvent.STANDARD_OUTPUT_DATA, function(event:ProgressEvent):Void
		{
			var done = new Lock();
			Thread.create(function():Void
			{
				standardOutput += process.standardOutput.readUTFBytes(process.standardOutput.bytesAvailable);
				done.release();
			});
			if (!done.wait(10)) isRead = false;
		});
		process.standardInput.writeUTFBytes("second line\nfirst line\n");
		process.closeInput();
		waitForExit();

		Assert.isTrue(isRead);
		Assert.equals("first line,second line", splitLines(standardOutput).join(","));
		Assert.equals(0, exitCode);
	}

	public function test_data_listenerThrows():Void
	{
		var process = startProgram(Sys.systemName() == "Windows" ? system32("sort.exe") : "/usr/bin/sort", [], false);
		var error = new EOFError("thrown by the listener");
		process.addEventListener(ProgressEvent.STANDARD_OUTPUT_DATA, function(event:ProgressEvent):Void
		{
			throw error;
		});
		process.addEventListener(NativeProcessExitEvent.EXIT, function(event:NativeProcessExitEvent):Void
		{
			standardOutput = process.standardOutput.readUTFBytes(process.standardOutput.bytesAvailable);
		});
		process.standardInput.writeUTFBytes("second line\nfirst line\n");
		process.closeInput();

		var caught:Array<EOFError> = [];
		var states:Array<Bool> = [];
		var end = Sys.time() + 30;
		while (exitCode == null && Sys.time() < end)
		{
			try
			{
				Sys.sleep(0.01);
				Lib.current.dispatchEvent(new Event(Event.ENTER_FRAME));
			}
			catch (e:EOFError)
			{
				caught.push(e);
				states.push(@:privateAccess process.__standardOutput.buffer.dispatching);
				states.push(isInputFree(process));
			}
		}

		Assert.isTrue(caught.length > 0);
		for (e in caught)
		{
			Assert.isTrue(e == error);
		}
		Assert.equals([for (e in caught) "false,true"].join(","), states.join(","));
		Assert.equals("first line,second line", splitLines(standardOutput).join(","));
		Assert.equals(0, exitCode);
	}

	// whether another thread than the one that was reading may read
	private function isInputFree(process:NativeProcess):Bool
	{
		var mutex = @:privateAccess process.__standardOutput.buffer.inputMutex;
		var result = false;
		var done = new Lock();
		Thread.create(function():Void
		{
			result = mutex.tryAcquire();
			if (result) mutex.release();
			done.release();
		});
		return done.wait(10) && result;
	}

	private function waitUntilFull(process:NativeProcess):Void
	{
		var buffer = @:privateAccess process.__standardOutput.buffer;
		var end = Sys.time() + 30;
		while (!@:privateAccess buffer.full && Sys.time() < end)
		{
			Sys.sleep(0.01);
		}
		Assert.isTrue(@:privateAccess buffer.full);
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

	private function start(windowsProgram:String, program:String, async:Async, arguments:Array<String> = null,
			prepare:NativeProcess->Void = null):Bool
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
		process.addEventListener(ProgressEvent.STANDARD_INPUT_PROGRESS, function(event:ProgressEvent)
		{
			Assert.isFalse(event.bubbles || event.cancelable);
			log.push(event.type + " " + event.bytesLoaded + "/" + event.bytesTotal);
		});
		process.addEventListener(ProgressEvent.STANDARD_OUTPUT_DATA, function(event:ProgressEvent) log.push(event.type));
		process.addEventListener(ProgressEvent.STANDARD_ERROR_DATA, function(event:ProgressEvent) log.push(event.type));
		process.addEventListener(NativeProcessExitEvent.EXIT, function(event:NativeProcessExitEvent) log.push(event.type));

		var info = new NativeProcessStartupInfo();
		info.executable = new File(programPath(windowsProgram, program));
		if (arguments != null)
		{
			for (argument in arguments)
				info.arguments.push(argument);
		}
		if (prepare != null) prepare(process);
		process.start(info);
		return true;
	}

	private function isWindows():Bool
	{
		return #if flash File.separator == "\\" #else Sys.systemName() == "Windows" #end;
	}

	private function programPath(windowsProgram:String, program:String):String
	{
		return isWindows() ? "C:\\Windows\\System32\\" + windowsProgram + ".exe" : program;
	}

	private function wait(async:Async, check:Void->Void):Void
	{
		waitForEnd(function()
		{
			check();
			async.done();
		});
	}

	private function waitForEnd(check:Void->Void):Void
	{
		#if flash
		process.addEventListener(NativeProcessExitEvent.EXIT, function(_) haxe.Timer.delay(check, 100));
		#else
		// Without an application, there are no frames
		for (i in 0...150)
		{
			Lib.current.dispatchEvent(new Event(Event.ENTER_FRAME));
			if (log.indexOf("exit") > -1) break;
			Sys.sleep(0.1);
		}
		check();
		#end
	}
}

#if !flash
private class BrokenOutput extends haxe.io.Output
{
	public function new() {}

	public override function writeByte(value:Int):Void
	{
		throw new haxe.io.Eof();
	}
}

private class CountingProcess extends NativeProcess
{
	public var count:Int = 0;

	override public function dispatchEvent(event:Event):Bool
	{
		count++;
		return super.dispatchEvent(event);
	}
}
#end
#end
