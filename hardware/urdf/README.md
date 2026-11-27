# Anthropomorphic arm descriptions

| Asset | Purpose |
| --- | --- |
| `neuroprosthesis.urdf` | Compact primitive URDF for the original workspace and overlap checks. |
| `neuroprosthesis_assembly.urdf` | Mesh-equipped URDF with the same joints, nominal inertias and collision envelopes. Mesh paths are relative to this file. |
| `joints.csv` | Joint axes, fixed transforms, limits, masses and driver ratios. |
| `visual_registration.csv` | Sources, signed axis permutations, separate link-envelope dimensions and mesh-reduction budgets. Positions and dimensions are metres. |
| `meshes/*.stl` | Registered and decimated visual meshes adapted from the Hanson Robotics right-side CAD, CC BY-SA 4.0. |

`build_cad_visuals` recreates the visual assets from the pinned source CAD when the upstream working copy is present. Mesh vertices are stored in metres. Each visual group shares a fitted coordinate transformation. This produces mechanically recognizable surfaces attached to the intended moving links. Placement and mesh simplification make these files visualization assets.

`run_assembly_motion` generates and executes the Simscape prescribed-motion model. In the Simulink viewer, open `neuroprosthesis_assembly.slx` from the `simulink` folder and run its five-second trajectory. A model callback locates the adjacent repository mesh folder, and the default profile lives in the model workspace. The output variables are joint positions and computed generalized forces or torques.
