# Copyright (C) 2014-2019  Kouhei Sutou <kou@clear-code.com>
#
# This library is free software; you can redistribute it and/or
# modify it under the terms of the GNU Lesser General Public
# License as published by the Free Software Foundation; either
# version 2.1 of the License, or (at your option) any later version.
#
# This library is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
# Lesser General Public License for more details.
#
# You should have received a copy of the GNU Lesser General Public
# License along with this library; if not, write to the Free Software
# Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301  USA

module DocTests
  class << self
    def included(test_case)
      test_case.class_eval do
        include FixtureHelper

        def fixture_path(*components)
          super("doc", *components)
        end

        sub_test_case("target?") do
          sub_test_case("extension") do
            def create_data(uri)
              data = ChupaText::Data.new
              data.body = ""
              data.uri = uri
              data
            end

            def test_doc
              assert_true(@decomposer.target?(create_data("document.doc")))
            end
          end

          sub_test_case("mime-type") do
            def create_data(mime_type)
              data = ChupaText::Data.new
              data.mime_type = mime_type
              data
            end

            def test_ms_word
              mime_type = "application/msword"
              assert_true(@decomposer.target?(create_data(mime_type)))
            end
          end
        end

        sub_test_case("decompose") do
          include DecomposeHelper

          sub_test_case("attributes") do
            def test_title
              assert_equal(["Title"], decompose("title"))
            end

            def test_author
              assert_equal([nil], decompose("author"))
            end

            def test_subject
              assert_equal(["Subject"], decompose("subject"))
            end

            def test_keywords
              assert_equal(["Keyword1, Keyword2"], decompose("keywords"))
            end

            def test_creator
              assert_equal(["Writer"], decompose("creator"))
            end

            def test_producer
              assert_equal(["LibreOffice X.Y"],
                           normalize_producers(decompose("producer")))
            end

            def test_creation_date
              assert_equal([nil], decompose("creation_date"))
            end

            private
            def decompose(attribute_name)
              super(fixture_path("attributes.doc")).collect do |data|
                data[attribute_name]
              end
            end
          end

          sub_test_case("one page") do
            def test_body
              assert_equal(["Page1\n"], decompose.collect(&:body))
            end

            private
            def decompose
              super(fixture_path("one-page.doc"))
            end
          end

          sub_test_case("multi pages") do
            def test_body
              assert_equal([<<-BODY], decompose.collect(&:body))
Page1
Page2
              BODY
            end

            private
            def decompose
              super(fixture_path("multi-pages.doc"))
            end
          end

          sub_test_case("abnormal exit") do
            def setup
              super
              # Use a different command to fail.
              # `ls` fails with LibreOffice's options.
              @decomposer = @decomposer.class.new(libreoffice: "ls")
            end

            def test_error
              assert_raise_with_message(ChupaText::ExternalCommandError,
                                        /<ls>: <output: <>\nerror: <.+>>/m) do
                decompose
              end
            end

            private
            def decompose
              super(fixture_path("one-page.doc"))
            end
          end

          sub_test_case("no PDF") do
            def setup
              super
              # Use a different command not to generate PDF.
              # `echo` succeeds but doesn't generate PDF.
              @decomposer = @decomposer.class.new(libreoffice: "echo")
            end

            def test_error
              assert_raise_with_message(
                ChupaText::ExternalCommandError,
                /<echo>: <LibreOffice may be running\noutput: <.+>\nerror: <>>/m) do
                decompose
              end
            end

            private
            def decompose
              super(fixture_path("one-page.doc"))
            end
          end
        end
      end
    end
  end
end
