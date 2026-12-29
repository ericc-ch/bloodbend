cat > "$work/tabs.ui" <<'X'
<interface>
  <object class="GtkWindow" id="window">
    <property name="title">Tabs</property>
    <property name="child"><object class="GtkBox">
      <property name="orientation">vertical</property>
      <child><object class="GtkStackSwitcher"><property name="stack">tabs</property></object></child>
      <child><object class="GtkStack" id="tabs">
        <child><object class="GtkStackPage">
          <property name="title">Windows</property>
          <property name="child"><object class="GtkBox">
            <property name="orientation">vertical</property>
            <child><object class="GtkToggleButton"><property name="label">Krita</property><property name="vexpand">1</property></object></child>
            <child><object class="GtkMenuButton">
              <property name="label">Menu</property>
              <property name="direction">up</property>
              <property name="popover"><object class="GtkPopover">
                <property name="child"><object class="GtkLabel"><property name="label">Popup</property><property name="height-request">450</property></object></property>
              </object></property>
            </object></child>
          </object></property>
        </object></child>
        <child><object class="GtkStackPage">
          <property name="title">Displays</property>
          <property name="child"><object class="GtkBox"><child><object class="GtkButton"><property name="label">Monitor</property><property name="hexpand">1</property><property name="vexpand">1</property></object></child></object></property>
        </object></child>
      </object></child>
    </object></property>
  </object>
</interface>
X
does compositor start headless --name tabs --type wland --size 1000x700
tabs=$(opened_on tabs gtk4-builder-tool preview "$work/tabs.ui")
does window wait-for-text --window "$tabs" --text Krita
does control click --ref "$(ref "$tabs" '"name":"Displays"')"
does window wait-for-text --window "$tabs" --text Monitor
does control click --ref "$(ref "$tabs" '"name":"Windows"')"
does window wait-for-text --window "$tabs" --text Krita
krita=$(ref "$tabs" '"name":"Krita"')
does mouse click --window "$tabs" --ref "$krita"
waits sh -c "bloodbend control read --ref $krita | grep -q '\"pressed\"\|\"checked\"'"
does mouse click --window "$tabs" --ref "$(ref "$tabs" '"name":"Menu"')"
does window wait-for-text --window "$tabs" --text Popup
no "a popup over a control, next to a hidden tab" 'label \"Popup\" is at that place' b mouse click --window "$tabs" --ref "$krita"
does compositor stop --name tabs
