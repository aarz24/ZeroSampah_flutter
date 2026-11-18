# ML Kit discovers ComponentRegistrar implementations from manifest metadata
# and creates them through reflection. AGP 9's strict R8 rules keep the classes
# but do not implicitly retain their no-argument constructors.
# https://developer.android.com/build/releases/agp-9-0-0-release-notes
-keep class * implements com.google.firebase.components.ComponentRegistrar {
    public <init>();
}
