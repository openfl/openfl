package openfl.desktop;

#if (haxe4 && !flash && sys && (!flash_doc_gen || air_doc_gen))
import haxe.Json;
import haxe.Serializer;
import haxe.Timer;
import haxe.io.Bytes;
import haxe.io.Eof;
import haxe.io.Output;
import openfl.errors.ArgumentError;
import openfl.errors.Error;
import openfl.errors.IllegalOperationError;
import openfl.errors.IOError;
import openfl.errors.RangeError;
import openfl.errors.TypeError;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.EventType;
import openfl.events.IOErrorEvent;
import openfl.events.NativeProcessExitEvent;
import openfl.events.ProgressEvent;
import openfl.filesystem.File;
import openfl.net.ObjectEncoding;
import openfl.utils._internal.AMFWriter;
import openfl.utils._internal.FrameLoop;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import openfl.utils.IDataInput;
import openfl.utils.IDataOutput;
import sys.FileSystem;
import sys.io.Process;
import sys.thread.Lock;
import sys.thread.Mutex;
import sys.thread.Thread;
#if hl
import hl.Gc;
#end

/**
	The NativeProcess class provides command line integration and general
	launching capabilities. The NativeProcess class lets an OpenFL application
	execute native processes on the host operating system. The OpenFL
	application can monitor the standard input (stdin) and standard output
	(stdout) stream of the process as well as the process's standard error
	(stderr) stream.

	The NativeProcess class and its capabilities are only available to Haxe
	"sys" targets and AIR applications installed with a native installer
	("extendedDesktop" profile applications). When debugging an AIR application,
	you can pass the `-profile extendedDesktop` argument to ADL to enable the
	NativeProcess functionality. At runtime, you can check the
	`NativeProcess.isSupported` property to to determine whether native process
	communication is supported.
**/
@:access(openfl.utils.ByteArrayData)
#if !openfl_debug
@:fileXml('tags="haxe,release"') @:noDebug
#end
class NativeProcess extends EventDispatcher
{
	/**
		Indicates if running native processes is supported in the current
		OpenFL target. This property returns `true` only when running on Haxe
		"sys" targets or the Adobe AIR "extendedDesktop" profile. In addition,
		`NativeProcess.isSupported` is always `false` for applications installed
		as an `.air` file. You must package an AIR application using the ADT
		`-target native` flag or the `-target bundle` flag in order to use the
		NativeProcess class in AIR.
	**/
	public static var isSupported(default, never):Bool = true;

	/**
		Constructs an uninitialized NativeProcess object. Call the `start()`
		method to start the process.
	**/
	public function new()
	{
		super();
		__standardInput = new OutboundPipe();
		__standardOutput = new InboundPipe();
		__standardError = new InboundPipe();
	}

	// How many seconds PipeBuffer.LIMIT bytes wait for somebody to read them, before what a process writes is not kept any more
	@:noCompletion private static var __unreadTimeout:Float = 5;

	@:noCompletion private var __inputClosed:Bool;
	@:noCompletion private var __process:Process;
	@:noCompletion private var __processKilled:Bool;

	/**
		Indicates if this native process is currently running. The process is
		running if you have called the `start()` method and the NativeProcess
		object has not yet dispatched an `exit` event. A NativeProcess instance
		corresponds to a single process on the underlying operating system. This
		property remains `true` as long as the underlying operating system
		process is executing (while the native process is starting and until the
		process returns an exit code to the operating system.)
	**/
	public var running(get, never):Bool;

	@:noCompletion private function get_running():Bool
	{
		return __process != null;
	}

	@:noCompletion private var __standardError:InboundPipe;

	/**
		Provides access to the standard error output from this native process.
		As data becomes available on this pipe, the NativeProcess object
		dispatches a ProgressEvent object. If you attempt to read data from this
		stream when no data is available, the NativeProcess object throw an
		EOFError exception.

		The type is IDataInput because data is input from the perspective of the
		current process, even though it is an output stream of the child
		process.
	**/
	public var standardError(get, never):IDataInput;

	@:noCompletion private function get_standardError():IDataInput
	{
		return __standardError;
	}

	@:noCompletion private var __standardOutput:InboundPipe;

	/**
		Provides access to the standard error output from this native process.
		As data becomes available on this pipe, the NativeProcess object
		dispatches a ProgressEvent object. If you attempt to read data from this
		stream when no data is available, the NativeProcess object throw an
		EOFError exception.

		The type is IDataInput because data is input from the perspective of the
		current process, even though it is an output stream of the child
		process.
	**/
	public var standardOutput(get, never):IDataInput;

	@:noCompletion private function get_standardOutput():IDataInput
	{
		return __standardOutput;
	}

	@:noCompletion private var __standardInput:OutboundPipe;

	/**
		Provides access to the standard input of this native process. Use this
		pipe to send data to this process. Each time data is written to the
		input property that data is written to the native process's input pipe
		as soon as possible.

		The type is IDataOutput because data is output from the perspective of
		the current process, even though it is an input stream of the child
		process.
	**/
	public var standardInput(get, never):IDataOutput;

	@:noCompletion private function get_standardInput():IDataOutput
	{
		return __standardInput;
	}

	override public function addEventListener<T>(type:EventType<T>, listener:T->Void, useCapture:Bool = false, priority:Int = 0,
			useWeakReference:Bool = false):Void
	{
		super.addEventListener(type, listener, useCapture, priority, useWeakReference);

		// What comes from now on has a reader
		var name:String = type;
		if (name == ProgressEvent.STANDARD_OUTPUT_DATA && __standardOutput.buffer != null) __standardOutput.buffer.keep();
		if (name == ProgressEvent.STANDARD_ERROR_DATA && __standardError.buffer != null) __standardError.buffer.keep();
	}

	/**
		Closes the input stream on this process. Some command line applications
		wait until the input stream is closed to start some operations. Once the
		stream is closed it cannot be re-opened until the process exits and is
		started again.

		@event standardInputClose Dispatched during the call, unless the stream
								  is closed already.
	**/
	public function closeInput():Void
	{
		if (__process == null || __processKilled)
		{
			// no error or anything. simply return.
			return;
		}
		if (__inputClosed) return;
		__inputClosed = true;
		__process.stdin.close();
		// All of it was sent before the stream was closed
		__dispatchInputProgress();
		dispatchEvent(new Event(Event.STANDARD_INPUT_CLOSE));
	}

	@:noCompletion private static function __getExecutableError():ArgumentError
	{
		return new ArgumentError("Error #3214: NativeProcessStartupInfo.executable does not specify a valid executable file.", 3214);
	}

	// Data is sent while it is written, which may be in the middle of something else, or in another thread
	@:noCompletion private function __dispatchInputProgress():Void
	{
		if (!hasEventListener(ProgressEvent.STANDARD_INPUT_PROGRESS))
		{
			__standardInput.forgetWrites();
			return;
		}

		// What a listener writes is told in the next frame
		var count = __standardInput.countWrites();
		while (count-- > 0)
		{
			var bytesWritten = __standardInput.nextWrite();
			// A listener has closed the stream, which dispatches the others
			if (bytesWritten == -1) break;
			dispatchEvent(new ProgressEvent(ProgressEvent.STANDARD_INPUT_PROGRESS, false, false, bytesWritten, 0));
		}
	}

	/**
		Attempts to exit the native process.
	**/
	public function exit(force:Bool = false):Void
	{
		if (__process == null || __processKilled)
		{
			// no error or anything. simply return.
			return;
		}
		__processKilled = true;
		__standardOutput.buffer.stopWaiting();
		__standardError.buffer.stopWaiting();
		__process.kill();
	}

	/**
		The line that comes after `cmd.exe /c`, or `null` for another program. Process puts each argument in quotes, and
		cmd.exe finds none of its own commands, such as `type`, in quotes. A line without arguments is one that Process
		gives to cmd.exe as it is.
	**/
	@:noCompletion private static function __getLineForInterpreter(program:String, arguments:Array<String>):String
	{
		if (Sys.systemName() != "Windows" || arguments.length < 2 || arguments[0].toLowerCase() != "/c") return null;
		var interpreter = Sys.getEnv("COMSPEC");
		if (interpreter == null || interpreter.toLowerCase() != program.split("/").join("\\").toLowerCase()) return null;
		var line = [for (argument in arguments.slice(1)) __quoteForInterpreter(argument)];
		// The first one can be a whole command, such as "dir /b", which has no quotes when it gets to run in AIR either
		if (!__isProgram(arguments[1])) line[0] = arguments[1];
		return line.join(" ");
	}

	@:noCompletion private static function __isProgram(path:String):Bool
	{
		// It may be there without its ending
		var endings = Sys.getEnv("PATHEXT");
		for (ending in [""].concat(endings != null ? endings.split(";") : []))
		{
			if (FileSystem.exists(path + ending) && !FileSystem.isDirectory(path + ending)) return true;
		}
		return false;
	}

	@:noCompletion private static function __quoteForInterpreter(argument:String):String
	{
		var result = ~/(\\*)"/g.replace(argument, "$1$1\\\"");
		// AIR has quotes for the first two only. With a sign that joins commands in the middle, as in "a&b", it would run a
		// program b. An argument that starts with one, such as "&&" or "2>nul", is meant for cmd.exe
		if (argument == "" || ~/[ \t]/.match(argument) || ~/^(?![0-9]?[<>]|[&|]).*[&|<>^]/.match(argument))
		{
			result = '"' + ~/(\\+)$/.replace(result, "$1$1") + '"';
		}
		return result;
	}

	// What the system gives for a program that was ended is no code of the program's: -1 on Windows, which C++ may take
	// for a number without a sign, and 128 and the number of the signal elsewhere. Neko throws an error there. HashLink
	// ends a program on Windows with 0xCDCDCDCD, and gives 0x40000000 and the number of the signal elsewhere.
	@:noCompletion private static function __isCodeOfKill(exitCode:Float):Bool
	{
		#if hl
		if (exitCode == (0xCDCDCDCD : Int) || exitCode == 0x40000000 + 9 || exitCode == 0x40000000 + 15) return true;
		#end
		return exitCode == -1 || exitCode == 4294967295. || exitCode == 128 + 9 || exitCode == 128 + 15;
	}

	/**
		Starts the native process identified by the start up info specified.
		Once the process starts, all of the input and output streams will be
		opened. This method returns immediately after the request to start the
		specified process has been made to the operating system. The
		NativeProcess object throws an `IllegalOperationError` exception if the
		process is currently running. The process is running if the `running`
		property of the NativeProcess object returns `true`. If the operating
		system is unable to start the process, an `Error` is thrown.

		A NativeProcess instance corresponds to a single process on the
		underlying operating system. If you want to execute more than one
		instance of the same operating system process concurrently, you can
		create one NativeProcess instance per child process.

		You can call this method whenever the running property of the
		NativeProcess object returns `false`. This means that the NativeProcess
		object can be reused. In other words you can construct a NativeProcess
		instance, call the `start()` method, wait for the `exit` event, and then
		call the `start()` method again. You may use a different
		NativeProcessStartupInfo object as the `info` parameter value in the
		subsequent call to the `start()` method.

		The NativeProcess class and its capabilities are only available to Haxe
		"sys" targets and AIR applications installed with a native installer.
		When debugging AIR, you can pass the `-profile extendedDesktop` argument
		to ADL to enable the NativeProcess functionality. Check the
		`NativeProcess.isSupported` property to to determine whether native
		process communication is supported.

		**Important security considerations:**

		The native process API can run any executable on the user's system. Take
		extreme care when constructing and executing commands. If any part of a
		command to be executed originates from an external source, carefully
		validate that the command is safe to execute. Likewise, your OpenFL
		application should validate data passed to a running process.

		However, validating input can be difficult. To avoid such difficulties,
		it is best to write a native application (such as an EXE file on
		Windows) that has specific APIs. These APIs should process only those
		commands specifically required by the OpenFL application. For example,
		the native application may accept only a limited set of instructions via
		the standard input stream.

		AIR on Windows does not allow you to run .bat files directly. Windows
		.bat files are executed by the command interpreter application
		(cmd.exe). When you invoke a .bat file, this command application can
		interpret arguments passed to the command as additional applications to
		launch. A malicious injection of extra characters in the argument string
		could cause cmd.exe to execute a harmful or insecure application. For
		example, without proper data validation, your AIR application may call
		`myBat.bat myArguments c:/evil.exe`. The command application would
		launch the evil.exe application in addition to running your batch file.

		If you call the `start()` method with a .bat file, the NativeProcess
		object throws an exception. The message property of the Error object
		contains the string "Error #3219: The NativeProcess could not be
		started."

		_OpenFL target support:_ Except when targeting AIR, .bat and .cmd files
		can be started on Windows, but error 3219 is thrown when one of their
		arguments contains a character that cmd.exe may read as more than text:
		`"`, `%`, `&`, `|`, `<`, `>`, `^`, or the end of a line.
	**/
	public function start(info:NativeProcessStartupInfo):Void
	{
		if (info == null) throw new TypeError("Error #1009: Cannot access a property or method of a null object reference.", 1009);
		if (__process != null)
		{
			throw new IllegalOperationError("Error #3213: Cannot perform operation while NativeProcess is running.", 3213);
		}
		if (info.executable == null) throw __getExecutableError();

		var args:Array<String> = [];
		var vectorArgs = info.arguments;
		if (vectorArgs != null)
		{
			for (i in 0...vectorArgs.length)
			{
				args.push(vectorArgs[i]);
			}
		}
		var workingDirectory = info.workingDirectory;
		if (workingDirectory != null && !workingDirectory.isDirectory)
		{
			throw new ArgumentError("Error #3215: NativeProcessStartupInfo.workingDirectory does not specify a valid directory.", 3215);
		}
		if (__isUnsafe(info.executable.nativePath, args))
		{
			throw new Error("Error #3219: The NativeProcess could not be started. 'An argument contains a character that cmd.exe may run as a command.'",
				3219);
		}
		var newProcess = __createProcess(info.executable, args, workingDirectory);
		__processKilled = false;
		__inputClosed = false;
		__process = newProcess;
		var process = __process;
		var standardOutput = __standardOutput.open();
		var standardError = __standardError.open();
		__standardInput.open(#if hl new HashLinkStdin(__process) #else __process.stdin #end);
		__standardInput.forgetWrites();
		__standardInput.takeFailure();

		var pendingExitCode:Null<Float> = null;
		var pendingExitCodeMutex = new Mutex();

		function dispatchData(buffer:PipeBuffer, type:EventType<ProgressEvent>):Void
		{
			buffer.dropUnread(hasEventListener(type), __unreadTimeout);

			var bytesLoaded = buffer.startDispatching();
			if (bytesLoaded > 0)
			{
				#if openfl_pool_events
				var dataEvent = ProgressEvent.__pool.get();
				dataEvent.type = type;
				dataEvent.bytesLoaded = bytesLoaded;
				dataEvent.bytesTotal = 0;
				#else
				var dataEvent = new ProgressEvent(type, false, false, bytesLoaded, 0);
				#end

				try
				{
					// No lock is held, as a listener may wait for another thread that reads
					dispatchEvent(dataEvent);
				}
				catch (e:Dynamic)
				{
					buffer.endDispatching();
					PipeBuffer.rethrow(e);
				}

				#if openfl_pool_events
				ProgressEvent.__pool.release(dataEvent);
				#end
			}
			buffer.endDispatching();
		}

		function dispatchError(buffer:PipeBuffer, type:EventType<IOErrorEvent>):Void
		{
			var error = buffer.takeError();
			if (error != null) dispatchEvent(new IOErrorEvent(type, false, false, error.message, error.errorID));
		}

		function update():Void
		{
			__dispatchInputProgress();
			if (__standardInput.takeFailure())
			{
				dispatchEvent(new IOErrorEvent(IOErrorEvent.STANDARD_INPUT_IO_ERROR, false, false,
					"Error #3218: Error while writing data to NativeProcess.standardInput.", 3218));
			}

			// Asked first: when there is one, all that the process has written is there too, and is dispatched before it
			pendingExitCodeMutex.acquire();
			var exitCode = pendingExitCode;
			pendingExitCodeMutex.release();

			dispatchData(standardOutput, ProgressEvent.STANDARD_OUTPUT_DATA);
			dispatchData(standardError, ProgressEvent.STANDARD_ERROR_DATA);
			dispatchError(standardOutput, IOErrorEvent.STANDARD_OUTPUT_IO_ERROR);
			dispatchError(standardError, IOErrorEvent.STANDARD_ERROR_IO_ERROR);

			if (exitCode != null)
			{
				FrameLoop.remove(update);
				if (!__processKilled)
				{
					dispatchEvent(new Event(Event.STANDARD_OUTPUT_CLOSE));
					dispatchEvent(new Event(Event.STANDARD_ERROR_CLOSE));
				}
				if (!__inputClosed) dispatchEvent(new Event(Event.STANDARD_INPUT_CLOSE));
				// One that had ended by itself before exit() keeps its own
				if (__processKilled && __isCodeOfKill(exitCode)) exitCode = Math.NaN;
				dispatchEvent(new NativeProcessExitEvent(NativeProcessExitEvent.EXIT, false, false, exitCode));

				// One of the listeners of these events may have called start() again
				if (__standardOutput.buffer == standardOutput) __standardOutput.ended = true;
				if (__standardError.buffer == standardError) __standardError.ended = true;
			}
		}
		FrameLoop.add(update);

		var readersDone = new Lock();
		function createReaderThread(buffer:PipeBuffer, read:Bytes->Int):Void
		{
			Thread.create(function():Void
			{
				var bytes = Bytes.alloc(PipeBuffer.READ_LENGTH);
				while (!__processKilled)
				{
					try
					{
						// waits until the process writes something
						buffer.add(bytes, read(bytes));
					}
					catch (e:Eof)
					{
						// this is normal when the process exits
						break;
					}
					catch (e:Dynamic)
					{
						buffer.setError(new IOError(Std.string(e)));
						break;
					}
					buffer.waitWhileFull();
				}
				readersDone.release();
			});
		}
		function createExitThread():Void
		{
			Thread.create(function():Void
			{
				// both of them
				readersDone.wait();
				readersDone.wait();

				var result = Math.NaN;
				try
				{
					result = #if hl HashLinkProcess.waitForExit(process) #else process.exitCode(true) #end;
				}
				catch (e:Dynamic)
				{
					// may throw "process killed by signal 9"
				}
				process.close();

				__standardInput.output = null;
				__process = null;

				pendingExitCodeMutex.acquire();
				pendingExitCode = result;
				pendingExitCodeMutex.release();
			});
		}
		createReaderThread(standardOutput, function(bytes:Bytes):Int
		{
			return #if hl HashLinkProcess.readStdout(process, bytes) #else process.stdout.readBytes(bytes, 0, bytes.length) #end;
		});
		createReaderThread(standardError, function(bytes:Bytes):Int
		{
			return #if hl HashLinkProcess.readStderr(process, bytes) #else process.stderr.readBytes(bytes, 0, bytes.length) #end;
		});
		createExitThread();
	}

	/**
		Whether an argument could start another program. Windows runs batch files
		with cmd.exe, which looks for commands and variables in what they are
		given, and no way to quote them holds in every batch file.
	**/
	@:noCompletion private static function __isUnsafe(path:String, args:Array<String>):Bool
	{
		// Windows leaves out dots and spaces at the end of a name
		if (Sys.systemName() != "Windows" || !~/\.(bat|cmd)[. ]*$/i.match(path)) return false;

		for (arg in args)
		{
			if (~/["%&|<>^\r\n]/.match(arg)) return true;
		}
		return false;
	}

	@:noCompletion private function __createProcess(executable:File, args:Array<String>, workingDirectory:File):Process
	{
		var process:Process = null;
		var error:Dynamic = null;
		var folder:String = null;

		try
		{
			if (workingDirectory != null)
			{
				folder = Sys.getCwd();
				Sys.setCwd(workingDirectory.nativePath);
			}

			var program = executable.nativePath;
			var line = __getLineForInterpreter(program, args);
			process = line != null ? new Process(line) : new Process(program, args, false);
		}
		catch (e:Dynamic)
		{
			error = e;
		}

		// The new process has it, and this one goes on in its own, whatever happened
		if (folder != null) Sys.setCwd(folder);

		if (process == null)
		{
			// Asked only now, as the system also finds programs by their name alone
			if (!executable.exists || executable.isDirectory) throw __getExecutableError();
			throw new Error("Error #3219: The NativeProcess could not be started. '" + error + "'", 3219);
		}

		return process;
	}
}

// What a process has written to one of its streams, from when a thread reads it until the program does
private class PipeBuffer
{
	public static inline var READ_LENGTH:Int = 32768;

	// Up to so many bytes that the program has not read, the thread goes on at once. AIR stops at 32768 when there is a
	// listener, and holds the process up until something is read. That would stop programs that ran before, which wait for
	// more than that, or listen without ever reading. So the thread goes on here too, but with only one read a second.
	public static inline var LIMIT:Int = 4194304;

	// What the program reads
	private var input:ByteArray = new ByteArray();
	private var inputMutex:Mutex = new Mutex();

	// What came since. The thread waits for no other mutex than this one, which nobody holds for long.
	private var arrived:ByteArray = new ByteArray();
	private var arrivedMutex:Mutex = new Mutex();

	private var bytesLoaded:Int = 0;
	private var bytesUnread:Int = 0;
	private var dispatching:Bool = false;
	private var dropping:Bool = false;
	private var error:IOError;
	private var full:Bool = false;
	private var room:Lock = new Lock();
	private var unwantedSince:Float = -1;
	private var used:Bool = false;

	public function new() {}

	public function add(bytes:Bytes, length:Int):Void
	{
		// nothing, when a process writes nothing
		if (length <= 0) return;

		arrivedMutex.acquire();
		if (!dropping)
		{
			arrived.writeBytes(bytes, 0, length);
		}
		arrivedMutex.release();
	}

	// For a second at most
	public function waitWhileFull():Void
	{
		arrivedMutex.acquire();
		full = !dropping && bytesUnread + arrived.length >= LIMIT;
		var mustWait = full;
		arrivedMutex.release();
		if (mustWait) room.wait(1);
	}

	public function stopWaiting():Void
	{
		room.release();
	}

	public function setError(value:IOError):Void
	{
		arrivedMutex.acquire();
		error = value;
		arrivedMutex.release();
	}

	public function takeError():IOError
	{
		arrivedMutex.acquire();
		var result = error;
		error = null;
		arrivedMutex.release();
		return result;
	}

	// Gives what the function returns, which reads what is there. Any thread may do that.
	public function read<T>(readInput:ByteArray->T):T
	{
		inputMutex.acquire();
		used = true;
		keep();
		// While an event is dispatched, there is what it tells of, and the next event tells of the rest
		if (!dispatching) takeArrived();

		var result:T = null;
		try
		{
			result = readInput(input);
		}
		catch (e:Dynamic)
		{
			// Such as an EOFError. Other threads would wait for ever otherwise.
			inputMutex.release();
			rethrow(e);
		}
		makeRoom();
		inputMutex.release();
		return result;
	}

	// Throws what was caught, and keeps where it came from
	public static function rethrow(error:Dynamic):Void
	{
		#if cpp
		cpp.Lib.rethrow(error);
		#elseif neko
		neko.Lib.rethrow(error);
		#elseif hl
		hl.Api.rethrow(error);
		#else
		throw error;
		#end
	}

	public function setEndian(value:Endian):Void
	{
		inputMutex.acquire();
		input.endian = value;
		inputMutex.release();
	}

	// Gives how many bytes came since the last event. No more than these may be read until endDispatching().
	public function startDispatching():Int
	{
		inputMutex.acquire();
		takeArrived();
		dispatching = true;
		var result = bytesLoaded;
		bytesLoaded = 0;
		inputMutex.release();
		return result;
	}

	public function endDispatching():Void
	{
		inputMutex.acquire();
		dispatching = false;
		inputMutex.release();
	}

	// There is somebody who may read what comes from now on
	public function keep():Void
	{
		arrivedMutex.acquire();
		dropping = false;
		arrivedMutex.release();
	}

	// AIR keeps nothing without a listener. Here, a program may also ask for bytesAvailable now and then, so it is only given
	// up when there is a lot, and nobody listens, or has ever read or asked, for some time.
	public function dropUnread(hasListener:Bool, timeout:Float):Void
	{
		inputMutex.acquire();
		arrivedMutex.acquire();
		if (hasListener || used || !full)
		{
			unwantedSince = -1;
		}
		else if (unwantedSince == -1)
		{
			unwantedSince = Timer.stamp();
		}
		else if (Timer.stamp() - unwantedSince >= timeout)
		{
			// All of it, and all that comes until there is a reader, who could not know where the rest starts
			dropping = true;
			input.clear();
			arrived.clear();
			bytesLoaded = 0;
		}
		arrivedMutex.release();
		makeRoom();
		inputMutex.release();
	}

	private function takeArrived():Void
	{
		arrivedMutex.acquire();
		if (arrived.length > 0)
		{
			bytesLoaded += arrived.length;
			if (input.position * 2 >= input.length)
			{
				// Most of it was read, and is not needed any more
				var unread = new ByteArray();
				unread.endian = input.endian;
				if (input.bytesAvailable > 0) unread.writeBytes(input, input.position);
				input = unread;
				input.position = 0;
			}
			var position = input.position;
			input.position = input.length;
			input.writeBytes(arrived);
			input.position = position;
			arrived = new ByteArray();
		}
		bytesUnread = input.bytesAvailable;
		arrivedMutex.release();
	}

	private function makeRoom():Void
	{
		arrivedMutex.acquire();
		bytesUnread = input.bytesAvailable;
		if (full && bytesUnread + arrived.length < LIMIT)
		{
			full = false;
			room.release();
		}
		arrivedMutex.release();
	}
}

#if hl
// To collect garbage, HashLink stops every thread, and waits for those that are
// not in a blocking section. sys.io.Process does not enter one while it waits
// for the other process, so that a thread that allocates memory, or calls
// System.gc(), would freeze the application until that process does something.
//
// Nothing may be allocated in a blocking section, not even an exception, so it
// has nothing but the call of the native function.
@:access(sys.io.Process)
private class HashLinkProcess
{
	public static function readStdout(process:Process, bytes:Bytes):Int
	{
		var handle = process.p;
		var data = bytes.getData().bytes;
		var length = bytes.length;
		Gc.blocking(true);
		var result = __readStdout(handle, data, 0, length);
		Gc.blocking(false);
		if (result < 0)
		{
			throw new Eof();
		}
		return result;
	}

	public static function readStderr(process:Process, bytes:Bytes):Int
	{
		var handle = process.p;
		var data = bytes.getData().bytes;
		var length = bytes.length;
		Gc.blocking(true);
		var result = __readStderr(handle, data, 0, length);
		Gc.blocking(false);
		if (result < 0)
		{
			throw new Eof();
		}
		return result;
	}

	public static function writeStdin(process:Process, bytes:Bytes, position:Int, length:Int):Int
	{
		var handle = process.p;
		var data = bytes.getData().bytes;
		Gc.blocking(true);
		var result = __writeStdin(handle, data, position, length);
		Gc.blocking(false);
		if (result < 0)
		{
			throw new Eof();
		}
		return result;
	}

	public static function waitForExit(process:Process):Int
	{
		var handle = process.p;
		Gc.blocking(true);
		var result = __exit(handle, null);
		Gc.blocking(false);
		return result;
	}

	@:hlNative("std", "process_stdout_read")
	@:noCompletion private static function __readStdout(process:HashLinkProcessHandle, bytes:hl.Bytes, position:Int, length:Int):Int
	{
		return 0;
	}

	@:hlNative("std", "process_stderr_read")
	@:noCompletion private static function __readStderr(process:HashLinkProcessHandle, bytes:hl.Bytes, position:Int, length:Int):Int
	{
		return 0;
	}

	@:hlNative("std", "process_stdin_write")
	@:noCompletion private static function __writeStdin(process:HashLinkProcessHandle, bytes:hl.Bytes, position:Int, length:Int):Int
	{
		return 0;
	}

	@:hlNative("std", "process_exit")
	@:noCompletion private static function __exit(process:HashLinkProcessHandle, running:hl.Ref<Bool>):Int
	{
		return 0;
	}
}

private typedef HashLinkProcessHandle = hl.Abstract<"hl_process">;

private class HashLinkStdin extends Output
{
	@:noCompletion private var __process:Process;
	@:noCompletion private var __byte:Bytes;

	public function new(process:Process)
	{
		__process = process;
		__byte = Bytes.alloc(1);
	}

	override public function writeByte(value:Int):Void
	{
		__byte.set(0, value);
		HashLinkProcess.writeStdin(__process, __byte, 0, 1);
	}

	override public function writeBytes(bytes:Bytes, position:Int, length:Int):Int
	{
		return HashLinkProcess.writeStdin(__process, bytes, position, length);
	}

	override public function close():Void
	{
		__process.stdin.close();
	}
}
#end

private class InboundPipe implements IDataInput
{
	public function new() {}

	// Null before the first process runs
	public var buffer:PipeBuffer;
	// Whether the process has ended. What it wrote may still be read.
	public var ended:Bool = true;
	private var chosenEndian:Endian = new ByteArray().endian;

	public function open():PipeBuffer
	{
		buffer = new PipeBuffer();
		buffer.setEndian(chosenEndian);
		ended = false;
		return buffer;
	}

	private function getBuffer():PipeBuffer
	{
		var buffer = this.buffer;
		if (buffer == null || (ended && bytesAvailable == 0))
		{
			throw new IllegalOperationError("Cannot perform operation on a NativeProcess that is not running.", 3212);
		}
		return buffer;
	}

	public var bytesAvailable(get, never):Int;

	private function get_bytesAvailable():Int
	{
		var buffer = this.buffer;
		return buffer == null ? 0 : buffer.read(function(input) return input.bytesAvailable);
	}

	public var endian(get, set):Endian;

	private function get_endian():Endian
	{
		return chosenEndian;
	}

	private function set_endian(value:Endian):Endian
	{
		var buffer = this.buffer;
		if (buffer != null) buffer.setEndian(value);
		return chosenEndian = value;
	}

	public var objectEncoding:ObjectEncoding = ObjectEncoding.DEFAULT;

	public function readBoolean():Bool
	{
		return getBuffer().read(function(input) return input.readBoolean());
	}

	public function readFloat():Float
	{
		return getBuffer().read(function(input) return input.readFloat());
	}

	public function readDouble():Float
	{
		return getBuffer().read(function(input) return input.readDouble());
	}

	public function readByte():Int
	{
		return getBuffer().read(function(input) return input.readByte());
	}

	public function readUnsignedByte():UInt
	{
		return getBuffer().read(function(input) return input.readUnsignedByte());
	}

	public function readShort():Int
	{
		return getBuffer().read(function(input) return input.readShort());
	}

	public function readUnsignedShort():UInt
	{
		return getBuffer().read(function(input) return input.readUnsignedShort());
	}

	public function readInt():Int
	{
		return getBuffer().read(function(input) return input.readInt());
	}

	public function readUnsignedInt():UInt
	{
		return getBuffer().read(function(input) return input.readUnsignedInt());
	}

	public function readBytes(bytes:ByteArray, offset:Int = 0, length:Int = 0):Void
	{
		getBuffer().read(function(input)
		{
			input.readBytes(bytes, offset, length);
			return true;
		});
	}

	public function readUTF():String
	{
		return getBuffer().read(function(input) return input.readUTF());
	}

	public function readUTFBytes(length:Int):String
	{
		return getBuffer().read(function(input) return input.readUTFBytes(length));
	}

	public function readMultiByte(length:Int, charSet:String):String
	{
		return getBuffer().read(function(input) return input.readMultiByte(length, charSet));
	}

	public function readObject():Dynamic
	{
		return getBuffer().read(function(input):Dynamic
		{
			input.objectEncoding = objectEncoding;
			return input.readObject();
		});
	}
}

private class OutboundPipe implements IDataOutput
{
	public function new() {}

	public var output:Output;

	private var chosenEndian:Endian = LITTLE_ENDIAN;
	// How many bytes each write sent that no event has told of
	private var writes:List<Int> = new List();
	private var writesMutex:Mutex = new Mutex();

	public function open(output:Output):Void
	{
		output.bigEndian = chosenEndian == BIG_ENDIAN;
		this.output = output;
	}

	/**
		Takes the length of the oldest write, or -1 if there is none.
	**/
	public function nextWrite():Int
	{
		writesMutex.acquire();
		var length = writes.length > 0 ? writes.pop() : -1;
		writesMutex.release();
		return length;
	}

	public function countWrites():Int
	{
		writesMutex.acquire();
		var count = writes.length;
		writesMutex.release();
		return count;
	}

	public function forgetWrites():Void
	{
		writesMutex.acquire();
		writes.clear();
		writesMutex.release();
	}

	private function addWrite(length:Int):Void
	{
		writesMutex.acquire();
		writes.add(length);
		writesMutex.release();
	}

	// Whether a write has failed since it was last asked. It is told in an event, as nobody can know before a write that the
	// process has ended
	public function takeFailure():Bool
	{
		var result = hasFailed;
		hasFailed = false;
		return result;
	}

	private var hasFailed:Bool = false;

	private function getOutput():Output
	{
		// The thread that waits for the end of the process takes it away
		var output = this.output;
		if (output == null)
		{
			throw new IllegalOperationError("Cannot perform operation on a NativeProcess that is not running.", 3212);
		}
		return output;
	}

	private function send(write:Output->Void, length:Int):Void
	{
		var output = getOutput();

		try
		{
			write(output);
		}
		catch (e:Dynamic)
		{
			hasFailed = true;
			return;
		}

		addWrite(length);
	}

	private function sendBytes(bytes:ByteArray, offset:Int, length:Int):Void
	{
		send(function(output) output.writeFullBytes(bytes, offset, length), length);
	}

	public var endian(get, set):Endian;

	private function get_endian():Endian
	{
		return chosenEndian;
	}

	private function set_endian(value:Endian):Endian
	{
		// Another thread takes it away when the process has ended
		var output = this.output;
		if (output != null) output.bigEndian = value == BIG_ENDIAN;
		return chosenEndian = value;
	}

	public var objectEncoding:ObjectEncoding = ObjectEncoding.DEFAULT;

	public function writeBoolean(value:Bool):Void
	{
		send(function(output) output.writeByte(value ? 1 : 0), 1);
	}

	public function writeByte(value:Int):Void
	{
		send(function(output) output.writeByte(value), 1);
	}

	public function writeDouble(value:Float):Void
	{
		send(function(output) output.writeDouble(value), 8);
	}

	public function writeFloat(value:Float):Void
	{
		send(function(output) output.writeFloat(value), 4);
	}

	public function writeInt(value:Int):Void
	{
		send(function(output) output.writeInt32(value), 4);
	}

	public function writeShort(value:Int):Void
	{
		// writeInt16() refuses the values that need more than 15 bits
		send(function(output) output.writeUInt16(value & 0xFFFF), 2);
	}

	public function writeUnsignedInt(value:UInt):Void
	{
		send(function(output) output.writeInt32(value), 4);
	}

	public function writeBytes(bytes:ByteArray, offset:Int = 0, length:Int = 0):Void
	{
		getOutput();
		var available:Int = bytes.length;
		if (offset < 0 || offset > available || length < 0 || length > available - offset)
		{
			throw new RangeError("Error #2006: The supplied index is out of bounds.", 2006);
		}
		if (length == 0)
		{
			length = available - offset;
		}
		sendBytes(bytes, offset, length);
	}

	public function writeUTF(value:String):Void
	{
		// a string that is too long throws here, before anything is written
		var bytes = new ByteArray();
		bytes.endian = endian;
		bytes.writeUTF(value);
		sendBytes(bytes, 0, bytes.length);
	}

	public function writeUTFBytes(value:String):Void
	{
		send(function(output) output.writeString(value), Bytes.ofString(value).length);
	}

	public function writeMultiByte(value:String, charSet:String):Void
	{
		var bytes = new ByteArray();
		bytes.writeMultiByte(value, charSet);
		sendBytes(bytes, 0, bytes.length);
	}

	public function writeObject(object:Dynamic):Void
	{
		getOutput();
		switch (objectEncoding)
		{
			case AMF0, AMF3:
				var bytes = AMFWriter.encode(objectEncoding, object);
				sendBytes(bytes, 0, bytes.length);

			case HXSF:
				var value = Serializer.run(object);
				writeUTF(value);

			case JSON:
				var value = Json.stringify(object);
				writeUTF(value);

			default:
				return;
		}
	}
}
#elseif flash
#if air
typedef NativeProcess = flash.desktop.NativeProcess;
#end
#end
