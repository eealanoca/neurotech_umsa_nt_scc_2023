# Source mechanical design

Hanson Robotics publishes Gerardo Morales's Anthropomorphic Robot Hand and Arm CAD under CC BY-SA 4.0. The cited revision is `36993754be1ed7671075b8253f69565af81eabbc`. Asset sizes and blob IDs are indexed in `data/manifests/hanson-files.csv`. The source package includes multiple SolidWorks 2017 assemblies and variant-specific nylon part exports.

The local checkout is excluded from version control. To restore it from the source host, run from the project directory:

```sh
git clone --filter=blob:none --no-checkout https://github.com/hansonrobotics/Anthropomorphic-Robot-Hand.git hardware/cad/hanson
git -C hardware/cad/hanson checkout 36993754be1ed7671075b8253f69565af81eabbc
```

The compact URDF uses independently written geometric primitives. Inspect the source assembly, mating constraints, cable routing and actuator drawings before deriving CAD geometry or control limits. Refer to the assembly and materials list for fabrication planning.
