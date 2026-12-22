package;

import openfl.display.NativeMenu;
import openfl.display.NativeMenuItem;
import openfl.errors.Error;
import openfl.events.EventDispatcher;
import utest.Assert;
import utest.Test;

/**
	What the tests of this group share. The values they expect are what Adobe AIR 32 gives on Windows,
	except where a test says otherwise.
**/
class MenuTest extends Test
{
	private function throws(f:Void->Void, type:Class<Dynamic>, id:Int, message:String, ?pos:haxe.PosInfos):Void
	{
		try
		{
			f();
		}
		catch (e:Error)
		{
			Assert.isOfType(e, type, null, pos);
			Assert.equals(id, e.errorID, null, pos);
			if (message != null) Assert.equals("Error #" + id + ": " + message, e.message, null, pos);
			return;
		}

		Assert.fail("Nothing was thrown", pos);
	}

	// The labels of the items
	private function labels(menu:NativeMenu, ?pos:haxe.PosInfos):String
	{
		Assert.equals(menu.numItems, menu.items.length, null, pos);
		return [for (item in menu.items) item.label].join(",");
	}

	private function menuOf(labels:Array<String>):NativeMenu
	{
		var menu = new NativeMenu();
		for (label in labels) menu.addItem(new NativeMenuItem(label));
		return menu;
	}

	private function log(entries:Array<String>, dispatcher:EventDispatcher, name:String, types:Array<String>):Void
	{
		for (type in types)
		{
			dispatcher.addEventListener(type, function(event)
			{
				entries.push(name + " " + event.type);
			});
		}
	}
}
