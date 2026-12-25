package;

#if ((haxe4 && sys) || air)
import openfl.errors.IOError;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.filesystem.File;
import openfl.filesystem.FileMode;
import openfl.filesystem.FileStream;
import openfl.system.Capabilities;
import utest.Assert;
import utest.Async;
import utest.Test;

/**
	Moves only what the test made to the trash: each run leaves a file or folder named "openfl-trash-test" there three
	times. What is expected is what AIR 32 does on Windows.
**/
class FileTrashTest extends Test
{
	private var directory:File;

	public function setup():Void
	{
		directory = File.createTempDirectory();
		directory.createDirectory();
	}

	public function teardown():Void
	{
		directory.deleteDirectory(true);
	}

	private function write(name:String):File
	{
		var file = new File(directory.nativePath + File.separator + name);
		var stream = new FileStream();
		stream.open(file, FileMode.WRITE);
		stream.writeUTFBytes("a");
		stream.close();
		return file;
	}

	private function checkError(file:File, errorID:Int, message:String):Void
	{
		try
		{
			file.moveToTrash();
			Assert.fail("no error");
		}
		catch (e:IOError)
		{
			Assert.equals(errorID, e.errorID);
			Assert.equals(message, e.message);
		}
	}

	public function test_missingFile():Void
	{
		checkError(directory.resolvePath("missing"), 3003, "Error #3003: File or directory does not exist.");
	}

	#if (flash || lime >= "8.4.0")
	#if !openfl_no_trash_tests
	public function test_moveToTrash():Void
	{
		var file = write("openfl-trash-test.txt");
		file.moveToTrash();
		Assert.isFalse(file.exists);

		var folder = directory.resolvePath("openfl-trash-test");
		folder.createDirectory();
		folder.moveToTrash();
		Assert.isFalse(folder.exists);
		Assert.isTrue(directory.exists);
	}

	@:timeout(20000)
	public function test_moveToTrashAsync(async:Async):Void
	{
		var file = write("openfl-trash-test.txt");
		file.addEventListener(IOErrorEvent.IO_ERROR, function(event:IOErrorEvent):Void
		{
			Assert.fail(event.text);
			async.done();
		});
		file.addEventListener(Event.COMPLETE, function(event:Event):Void
		{
			Assert.isFalse(file.exists);
			Assert.equals(file, event.target);
			async.done();
		});
		file.moveToTrashAsync();
	}
	#end

	public function test_openFile():Void
	{
		// Windows does not move a file that is open. Other systems do, and so does AIR 51
		if (#if sys Sys.systemName() != "Windows" #else !StringTools.startsWith(Capabilities.version, "WIN 32,") #end)
		{
			Assert.pass();
			return;
		}

		var file = write("open.txt");
		var stream = new FileStream();
		stream.open(file, FileMode.UPDATE);
		checkError(file, 2038, "Error #2038: File I/O Error.");
		Assert.isTrue(file.exists);
		stream.close();
	}
	#else
	public function test_withoutLime84():Void
	{
		var file = write("a.txt");
		checkError(file, 2038, "Error #2038: File I/O Error.");
		Assert.isTrue(file.exists);
	}
	#end

	@:timeout(20000)
	public function test_moveToTrashAsyncOfAMissingFile(async:Async):Void
	{
		var file = directory.resolvePath("missing");
		var isReturned = false;
		file.addEventListener(IOErrorEvent.IO_ERROR, function(event:IOErrorEvent):Void
		{
			Assert.isTrue(isReturned);
			Assert.equals(3003, event.errorID);
			Assert.equals("Error #3003: File or directory does not exist.", event.text);
			async.done();
		});
		file.moveToTrashAsync();
		isReturned = true;
	}

	#if !flash
	@:timeout(20000)
	public function test_moveToTrashAsyncOfAMissingFile_withoutAListener(async:Async):Void
	{
		// It is thrown then, once the main loop hears of it, where only this test can catch it
		var file = directory.resolvePath("missing");
		file.moveToTrashAsync();
		var worker = @:privateAccess file.__fileWorker;
		worker.onError.add(function(error:Dynamic):Void
		{
			worker.onError.cancel();
			Assert.equals(3003, (error : IOError).errorID);
			async.done();
		}, false, 1000);
	}
	#end
}
#end
