package;

import utest.Assert;
import utest.Test;

/**
	What a program does when the system opens no window for it.
**/
class NoWindowTest extends Test
{
	#if ((lime >= "8.4.0") && lime_cffi && integration && sys)
	private static inline var STARTED:String = "OPENFL_TEST_NO_WINDOW";

	public function test_endsWithAMessage()
	{
		// This is the program that the test started, which has got a window
		if (Sys.getEnv(STARTED) == "1")
		{
			Assert.pass();
			return;
		}

		#if hl
		// Sys.programPath() is not the program there, but its code
		var directory = lime.system.System.applicationDirectory;
		// On macOS that is where the files of the program are
		if (Sys.systemName() == "Mac") directory += "../MacOS/";
		var program = directory + lime.app.Application.current.meta.get("file");
		if (Sys.systemName() == "Windows") program += ".exe";
		#else
		var program = Sys.programPath();
		#end

		// SDL's driver without windows has no OpenGL, which a window drawn in software goes without
		var driver = Sys.getEnv("SDL_VIDEODRIVER");
		Sys.putEnv("SDL_VIDEODRIVER", "dummy");
		Sys.putEnv(STARTED, "1");
		var process = new sys.io.Process(program, ["--window-hardware=true"]);
		Sys.putEnv("SDL_VIDEODRIVER", driver != null ? driver : "");
		Sys.putEnv(STARTED, "");

		var message = process.stderr.readAll().toString();
		Assert.equals(1, process.exitCode());
		Assert.stringContains("Could not create a window", message);
		process.close();
	}
	#else
	@Ignored
	public function test_endsWithAMessage()
	{
		Assert.pass();
	}
	#end
}
