package;

import openfl.accessibility.AccessibilityImplementation;
import openfl.display.Sprite;
import openfl.errors.Error;
import openfl.errors.IllegalOperationError;
import openfl.geom.Rectangle;
import openfl.Lib;
import utest.Assert;
import utest.Test;

// The expected values are what AIR 32 gives
class AccessibilityImplementationTest extends Test
{
	private static function errorOf(f:Void->Void):String
	{
		try
		{
			f();
		}
		catch (error:Error)
		{
			return error.errorID + " " + error.message;
		}
		return "none";
	}

	public function test_new_()
	{
		var implementation = new AccessibilityImplementation();
		Assert.isFalse(implementation.stub);
		Assert.isTrue(implementation.errno == 0);

		implementation.stub = true;
		implementation.errno = 5;
		Assert.isTrue(implementation.stub);
		Assert.isTrue(implementation.errno == 5);
		// errno is a macro in C++, where the field needs help to keep its name
		Assert.equals(5, Reflect.field(implementation, "errno"));
	}

	public function test_defaults()
	{
		var implementation = new AccessibilityImplementation();
		for (childID in 0...2)
		{
			Assert.isNull(implementation.get_accName(childID));
			Assert.isNull(implementation.get_accValue(childID));
			Assert.isNull(implementation.get_accDefaultAction(childID));
			Assert.isNull(implementation.accLocation(childID));
			implementation.accDoDefaultAction(childID);
			implementation.accSelect(1, childID);
			Assert.equals("2143 Error #2143: AccessibilityImplementation.get_accRole() must be overridden from its default.",
				errorOf(function() implementation.get_accRole(childID)));
			Assert.equals("2144 Error #2144: AccessibilityImplementation.get_accState() must be overridden from its default.",
				errorOf(function() implementation.get_accState(childID)));
		}
		Assert.isNull(implementation.getChildIDArray());
		Assert.isNull(implementation.get_accSelection());
		Assert.isTrue(implementation.get_accFocus() == 0);
		Assert.isFalse(implementation.isLabeledBy(new Rectangle(0, 0, 10, 10)));
		Assert.isFalse(implementation.isLabeledBy(null));
		Assert.isTrue(implementation.errno == 0);
	}

	public function test_interactiveObject()
	{
		var sprite = new Sprite();
		Assert.isNull(sprite.accessibilityImplementation);

		var implementation = new ButtonImplementation();
		sprite.accessibilityImplementation = implementation;
		Assert.equals(implementation, sprite.accessibilityImplementation);
		Assert.isTrue(sprite.accessibilityImplementation.get_accRole(0) == 0x2B);
		Assert.isNull(new Sprite().accessibilityImplementation);

		sprite.accessibilityImplementation = null;
		Assert.isNull(sprite.accessibilityImplementation);
	}

	public function test_stage()
	{
		if (Lib.current == null || Lib.current.stage == null)
		{
			Assert.pass("There is no stage");
			return;
		}

		var stage = Lib.current.stage;
		for (value in [new AccessibilityImplementation(), null])
		{
			try
			{
				stage.accessibilityImplementation = value;
				Assert.fail("no error");
			}
			catch (error:IllegalOperationError)
			{
				Assert.equals(2071, error.errorID);
				Assert.equals("Error #2071: The Stage class does not implement this property or method.", error.message);
			}
		}
		Assert.isNull(stage.accessibilityImplementation);
	}
}

private class ButtonImplementation extends AccessibilityImplementation
{
	public function new()
	{
		super();
	}

	public override function get_accRole(childID:UInt):UInt
	{
		return 0x2B;
	}
}
