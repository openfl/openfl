package;

import openfl.desktop.NativeApplication;
import openfl.display.NativeMenu;
import utest.Assert;
import utest.Test;
#if (!flash && lime >= "8.4.0")
import lime.app.Application;
import lime.ui.KeyCode;
import lime.ui.Menu as LimeMenu;
import lime.ui.MenuItem as LimeMenuItem;
#end

class NativeApplicationMenuTest extends Test
{
	public function teardown():Void
	{
		NativeApplication.nativeApplication.menu = null;
		#if (!flash && lime >= "8.4.0")
		Application.current.menu = null;
		#end
	}

	public function test_supportsMenu():Void
	{
		#if (flash || lime < "8.4.0")
		// AIR 32 gives false on Windows
		Assert.isFalse(NativeApplication.supportsMenu);
		#else
		Assert.equals(Application.supportsMenu, NativeApplication.supportsMenu);
		#if windows
		Assert.isFalse(NativeApplication.supportsMenu);
		#end
		#end
	}

	public function test_menu():Void
	{
		// AIR 32 keeps the menu on Windows, where it is not displayed
		var application = NativeApplication.nativeApplication;
		if (!NativeApplication.supportsMenu) Assert.isNull(application.menu);
		var menu = new NativeMenu();
		menu.addSubmenu(new NativeMenu(), "App");
		application.menu = menu;
		Assert.equals(menu, application.menu);

		#if (!flash && lime >= "8.4.0")
		if (NativeApplication.supportsMenu)
		{
			menu.addSubmenu(new NativeMenu(), "File");
			Assert.same(["App", "File"], [for (item in Application.current.menu.items) item.label]);
		}
		else
		{
			Assert.isNull(Application.current.menu);
			Assert.equals(0, @:privateAccess menu.__views.length);
		}
		#end
	}

	#if (!flash && lime >= "8.4.0")
	public function test_menuStartsWithTheDefaultMenuBar():Void
	{
		// On macOS, Lime's menu is a copy of the default menu bar from the start
		var submenu = new LimeMenu();
		submenu.add(new LimeMenuItem("Quit")).keyCode = KeyCode.Q;
		var limeMenu = new LimeMenu();
		limeMenu.addSubmenu("App", submenu);
		Application.current.menu = limeMenu;

		var application = NativeApplication.nativeApplication;
		var menu = application.menu;
		Assert.equals(1, menu.numItems);
		Assert.equals("App", menu.getItemAt(0).label);
		Assert.equals("Quit", menu.getItemAt(0).submenu.getItemAt(0).label);
		Assert.equals("q", menu.getItemAt(0).submenu.getItemAt(0).keyEquivalent);
		// The same one each time, so that it can be changed
		Assert.equals(menu, application.menu);
	}
	#end
}
