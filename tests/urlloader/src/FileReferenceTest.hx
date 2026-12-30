package;

import openfl.errors.TypeError;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.events.ProgressEvent;
import openfl.net.FileReference;
import openfl.net.URLLoader;
import openfl.net.URLRequest;
import openfl.net.URLRequestHeader;
import openfl.utils.ByteArray;
import utest.Assert;
import utest.Async;
import utest.Test;

class FileReferenceTest extends Test
{
	#if !flash
	private var log:Array<String>;

	private function createFile():FileReference
	{
		log = [];
		var file = new FileReference();
		for (type in ["select", "open", "complete", "cancel"])
		{
			file.addEventListener(type, function(event) log.push(event.type));
		}
		return file;
	}
	#end

	#if (!desktop || !sys)
	@Ignored
	#end
	public function test_save()
	{
		#if (desktop && sys && !flash)
		// What the save dialog does with the file that was chosen
		var path = haxe.io.Path.join([Sys.getCwd(), "FileReferenceTest.txt"]);
		var file = createFile();
		var data = new ByteArray();
		data.writeUTFBytes("saved");
		@:privateAccess file.__data = data;
		@:privateAccess file.saveFileDialog_onSelect(path);
		Assert.equals("select open complete", log.join(" "));
		Assert.equals("FileReferenceTest.txt", file.name);
		Assert.equals("saved", sys.io.File.getContent(path));
		sys.FileSystem.deleteFile(path);

		// A download only has its place then
		file = createFile();
		@:privateAccess file.saveFileDialog_onSelect(path);
		Assert.equals("select", log.join(" "));
		Assert.isFalse(sys.FileSystem.exists(path));
		#end
	}

	#if (desktop && sys && !flash)
	private var folder:String;

	public function setup():Void
	{
		var temporary = Sys.getEnv("TEMP");
		if (temporary == null) temporary = "/tmp";
		folder = haxe.io.Path.join([temporary, "openfl-filereference-" + Std.random(0x3FFFFFFF)]);
		sys.FileSystem.createDirectory(folder);
	}

	public function teardown():Void
	{
		for (name in sys.FileSystem.readDirectory(folder))
		{
			var path = folder + "/" + name;
			if (sys.FileSystem.isDirectory(path)) sys.FileSystem.deleteDirectory(path);
			else
				sys.FileSystem.deleteFile(path);
		}
		sys.FileSystem.deleteDirectory(folder);
	}

	private function watch<T:FileReference>(file:T):T
	{
		log = [];
		for (type in ["select", "open", "progress", "complete", "cancel"])
		{
			file.addEventListener(type, function(event) log.push(event.type));
		}
		file.addEventListener(IOErrorEvent.IO_ERROR, function(event:IOErrorEvent) log.push(event.type + " " + event.errorID + " " + event.text));
		return file;
	}

	private function check(expected:String, ?pos:haxe.PosInfos):Void
	{
		Assert.equals(expected, log.join(", "), null, pos);
		log = [];
	}

	private function bytesOf(text:String):ByteArray
	{
		var bytes = new ByteArray();
		bytes.writeUTFBytes(text);
		return bytes;
	}

	/**
		A folder has the name that was chosen, so that no file can be written there.
	**/
	public function test_saveThatFails():Void
	{
		var path = folder + "/taken.txt";
		sys.FileSystem.createDirectory(path);
		var file = watch(new DialogFileReference());
		file.save("text", "taken.txt");
		check("");
		file.choose(path);
		check("select, open, ioError 2038 Error #2038: File I/O Error.");

		// and another one works after it
		file.save("text", "free.txt");
		file.choose(folder + "/free.txt");
		check("select, open, complete");
		Assert.equals("text", sys.io.File.getContent(folder + "/free.txt"));
	}

	public function test_loadOfAFileThatIsGone():Void
	{
		var path = folder + "/gone.txt";
		sys.io.File.saveContent(path, "text");
		var file = watch(new DialogFileReference());
		file.browse();
		file.pick(path);
		check("select");
		Assert.equals(4, Std.int(file.size));
		file.load();
		check("complete");
		Assert.equals("text", file.data.toString());

		sys.FileSystem.deleteFile(path);
		file.load();
		check("ioError 2038 Error #2038: File I/O Error.");

		// Gone before it was chosen
		file.browse();
		file.pick(path);
		check("select");
		Assert.equals("gone.txt", file.name);
		file.load();
		check("ioError 2038 Error #2038: File I/O Error.");
	}

	public function test_loadOfAnEmptyFile():Void
	{
		var path = folder + "/empty.txt";
		sys.io.File.saveContent(path, "");
		var file = watch(new DialogFileReference());
		file.pick(path);
		file.load();
		check("select, complete");
		Assert.equals(0, file.data.length);
	}

	/**
		Nothing is loaded before the user has chosen where to put it.
	**/
	public function test_download():Void
	{
		var path = folder + "/download.txt";
		var file = watch(new DialogFileReference());
		var request = new URLRequest("http://127.0.0.1:1/first");
		request.data = "data";
		request.requestHeaders.push(new URLRequestHeader("Name", "Value"));
		file.download(request, "download.txt");
		check("");
		Assert.equals("download.txt", file.defaultFileName);
		Assert.isNull(file.loader);

		// A program may use its request for the next one
		request.url = "http://127.0.0.1:1/second";
		request.requestHeaders.pop();
		file.choose(path);
		check("select, open");
		Assert.equals("http://127.0.0.1:1/first", file.loader.request.url);
		Assert.equals("data", file.loader.request.data);
		Assert.equals("Name", file.loader.request.requestHeaders[0].name);
		Assert.isFalse(sys.FileSystem.exists(path));

		file.loader.finish(bytesOf("downloaded"));
		check("progress, complete");
		Assert.equals("downloaded", sys.io.File.getContent(path));
		Assert.equals("download.txt", file.name);
	}

	public function test_downloadCanceled():Void
	{
		var file = watch(new DialogFileReference());
		file.download(new URLRequest("http://127.0.0.1:1/"), "download.txt");
		file.dismiss();
		check("cancel");
		Assert.isNull(file.loader);

		// by the program, while the dialog is open
		file.download(new URLRequest("http://127.0.0.1:1/"), "download.txt");
		file.cancel();
		file.choose(folder + "/download.txt");
		Assert.isNull(file.loader);

		// and by a listener for the choice
		file = watch(new DialogFileReference());
		file.addEventListener(Event.SELECT, function(_) file.cancel());
		file.download(new URLRequest("http://127.0.0.1:1/"), "download.txt");
		file.choose(folder + "/download.txt");
		check("select");
		Assert.isNull(file.loader);
	}

	public function test_downloadThatCannotBeWritten():Void
	{
		var path = folder + "/taken.txt";
		sys.FileSystem.createDirectory(path);
		var file = watch(new DialogFileReference());
		file.download(new URLRequest("http://127.0.0.1:1/"), "taken.txt");
		file.choose(path);
		file.loader.finish(bytesOf("downloaded"));
		check("select, open, progress, ioError 2038 Error #2038: File I/O Error.");
	}

	public function test_downloadWithoutRequest():Void
	{
		var file = watch(new DialogFileReference());
		try
		{
			file.download(null);
			Assert.fail();
		}
		catch (e:TypeError)
		{
			Assert.equals(2007, e.errorID);
		}
		check("");
		Assert.isNull(file.defaultFileName);
	}
	#end

	#if (!js || !html5)
	@Ignored
	#end
	@:timeout(5000)
	public function test_saveInBrowser(async:Async)
	{
		#if (js && html5)
		var file = createFile();
		@:privateAccess file.saveFileDialog_onSave("name.txt");
		Assert.equals("", log.join(" "));
		haxe.Timer.delay(function()
		{
			Assert.equals("select open complete", log.join(" "));
			async.done();
		}, 50);
		#else
		async.done();
		#end
	}
}

#if (desktop && sys && !flash)
/**
	Stands in for the user, who alone can answer a dialog, and for the server.
**/
@:access(openfl.net.FileReference)
private class DialogFileReference extends FileReference
{
	public var defaultFileName:String;
	public var loader:NotedLoader;

	public function choose(path:String):Void
	{
		saveFileDialog_onSelect(path);
	}

	public function dismiss():Void
	{
		saveFileDialog_onCancel();
	}

	public function pick(path:String):Void
	{
		openFileDialog_onSelect(path);
	}

	private override function __browseToOpen(filter:String):Void {}

	private override function __browseToSave(defaultFileName:String):Void
	{
		this.defaultFileName = defaultFileName;
	}

	private override function __createDownloadLoader():URLLoader
	{
		return loader = new NotedLoader();
	}
}

private class NotedLoader extends URLLoader
{
	public var request:URLRequest;

	public function finish(data:ByteArray):Void
	{
		this.data = data;
		dispatchEvent(new ProgressEvent(ProgressEvent.PROGRESS, false, false, data.length, data.length));
		dispatchEvent(new Event(Event.COMPLETE));
	}

	public override function load(request:URLRequest):Void
	{
		this.request = request;
		dispatchEvent(new Event(Event.OPEN));
	}

	public override function close():Void {}
}
#end
