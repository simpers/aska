defmodule Aska.UpdaterTest do
  use ExUnit.Case, async: true

  alias Aska.Updater

  doctest Updater

  describe "patchers/2" do
    test "runs everything by default" do
      assert Updater.patchers() == Updater.patchers(0, Updater.latest())
    end

    test "leaves out the version a project is at already" do
      assert Updater.patchers(Updater.latest(), Updater.latest()) == []
    end

    test "refuses a version that does not exist, and going back" do
      assert_raise ArgumentError, fn -> Updater.patchers(0, Updater.latest() + 1) end
      assert_raise ArgumentError, fn -> Updater.patchers(-1, 0) end
      assert_raise ArgumentError, fn -> Updater.patchers(1, 0) end
    end
  end

  describe "version_at/1" do
    test "is 0 before the first listed release" do
      assert Updater.version_at("0.0.1") == 0
    end

    test "has the version of this very Aska at the newest update version" do
      assert Updater.version_at(Mix.Project.config()[:version]) == Updater.latest()
    end

    test "takes a parsed version" do
      assert Updater.version_at(Version.parse!("0.2.0")) == 1
    end
  end
end
