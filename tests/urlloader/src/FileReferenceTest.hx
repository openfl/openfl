package;

import openfl.net.FileReference;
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
