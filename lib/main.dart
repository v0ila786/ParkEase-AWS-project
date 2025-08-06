import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:park_ease/Home.dart';
import 'package:park_ease/SetPriceScreen.dart';
import 'package:park_ease/register.dart';
import 'auth.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
    print('Firebase Initialized Successfully!');
  } catch (e) {
    print('Error initializing Firebase: $e');
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const LoginScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

final ButtonStyle flatButtonStyle = TextButton.styleFrom(
  fixedSize: const Size(342, 40),
  padding: const EdgeInsets.symmetric(horizontal: 16),
  side: const BorderSide(width: 2, color: Color(0xFFE2E8F0)),
);

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key}); // Accept the mode in the constructor

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isPasswordVisible = false;
  String? _errorMessage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: buildLoginForm(),
    );
  }

  Widget buildLoginForm() {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 0), // Add spacing at the top
            const Text(
              "Log In",
              style: TextStyle(
                color: Color(0xFF383A3D),
                fontSize: 24,
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w800,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              "Enter your email address",
              style: TextStyle(
                color: Color(0xFF616161),
                fontSize: 14,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w400,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),
            const Text('Email Address', style: TextStyle(
              color: Color(0xFF474646),
              fontSize: 12,
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
              height: 0.15,
              letterSpacing: 0.12,
            ),),
            const SizedBox(height: 10),
            buildEmailField(),
            const SizedBox(height: 15),
            const Text('Password', style: TextStyle(
              color: Color(0xFF474646),
              fontSize: 12,
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
              height: 0.15,
              letterSpacing: 0.12,
            ),),
            const SizedBox(height: 10),
            buildPasswordField(),
            const SizedBox(height: 12),

            // Show error message if there's any
            if (_errorMessage != null && _errorMessage!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(
                    color: Colors.red,
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),

            Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                const Text("Don't have an account? ", style: TextStyle(
                  color: Color(0xFF616161),
                  fontSize: 14,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w400,
                  height: 1.5,
                ),),
                const SizedBox(width: 0),
                buildRegisterButton(),
              ],
            ),
            const SizedBox(height: 28),
            Row(
              children: [
                Container(
                  width: 152,
                  decoration: const ShapeDecoration(
                    shape: RoundedRectangleBorder(
                      side: BorderSide(
                        width: 1,
                        strokeAlign: BorderSide.strokeAlignCenter,
                        color: Color(0xFFD1D1D1),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Text('Or', style: TextStyle(
                  color: Color(0xFF9E9E9E),
                  fontSize: 12,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w400,
                ),),
                const SizedBox(width: 12),
                Container(
                  width: 152,
                  decoration: const ShapeDecoration(
                    shape: RoundedRectangleBorder(
                      side: BorderSide(
                        width: 1,
                        strokeAlign: BorderSide.strokeAlignCenter,
                        color: Color(0xFFD1D1D1),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            buildContinueWithGoogleButton(),
            const SizedBox(height: 250),
            buildContinueButton(),
          ],
        ),
      ),
    );
  }

  Widget buildContinueWithGoogleButton() {
    return TextButton(
      style: flatButtonStyle,
      onPressed: () async {
        // Perform Google Sign-In
        User? user = await signInWithGoogle();
        if (user != null) {
          print("Google Sign-In Successful. Welcome, ${user.displayName}");

          try {
            // Check if the user's email is already in the 'users' collection
            QuerySnapshot userQuery = await FirebaseFirestore.instance
                .collection('users')
                .where('email', isEqualTo: user.email)
                .get();

            // If the user does not exist, add them to Firestore
            if (userQuery.docs.isEmpty) {
              await FirebaseFirestore.instance.collection('users').add({
                'email': user.email,
                'displayName': user.displayName,
                'photoURL': user.photoURL,
                'type': 'user', // Default type for new users
              });
              print("New user added to Firestore.");
            }

            // Now, query Firestore again to get the user's document by email
            userQuery = await FirebaseFirestore.instance
                .collection('users')
                .where('email', isEqualTo: user.email)
                .get();

            // Ensure that the user document exists in the query
            if (userQuery.docs.isNotEmpty) {
              DocumentSnapshot userDoc = userQuery.docs.first;
              String userType = userDoc['type'];

              if (userType == 'user') {
                // Navigate to homepage if the type is 'user'
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => HomeScreen(documentId: userDoc.id),
                  ),
                );
              } else if (userType == 'admin') {
                // Navigate to admin page if the type is 'admin'
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SetPriceScreen(),
                  ),
                );
              } else {
                // Handle unknown type
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Unknown user type'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            } else {
              // If the document doesn't exist, show an error message
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('User document does not exist.'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          } catch (e) {
            print("Error during user authentication: $e");
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('An error occurred. Please try again.'),
                backgroundColor: Colors.red,
              ),
            );
          }
        } else {
          print("Google Sign-In failed");
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Google Sign-In failed. Try again.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: SvgPicture.asset('assets/images/Google.svg'),
          ),
          const SizedBox(width: 8),
          const Text(
            'Continue with Google',
            style: TextStyle(
              color: Color(0xFF1E293B),
              fontSize: 14,
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }





  Widget buildRegisterButton() {
    return TextButton(
      onPressed: () {
        Navigator.push(context, MaterialPageRoute(
            builder: (context) => RegistrationScreen()));
      },
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
      ),
      child: const Text (
        'Register',
        style: TextStyle(
          color: Color(0xFFA66943),
          fontSize: 14,
          decoration: TextDecoration.underline,
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget buildEmailField() {
    return TextFormField(
      controller: _emailController,
      decoration: InputDecoration(
        hintText: 'abc123@gmail.com',
        alignLabelWithHint: true,
        hintStyle: const TextStyle(
          color: Color(0xFF94A3B8),
          fontSize: 14,
          fontFamily: 'Inter',
          fontWeight: FontWeight.w400,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(
            color: Color(0xFF94A3B8), // Default border color
            width: 1.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(
            color: Color(0xFFA66943), // Focused border color
            width: 2.0,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(
            color: Colors.red, // Error border color
            width: 2.0,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(
            color: Colors.red, // Focused error border color
            width: 2.0,
          ),
        ),
        errorStyle: const TextStyle(
          color: Colors.red,
          fontSize: 12,
          fontWeight: FontWeight.w400,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return '\u{2757}Email cannot be empty';
        }
        final emailRegex = RegExp(
            r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
        if (!emailRegex.hasMatch(value)) {
          return '\u{2757}Enter a valid email address';
        }
        return null;
      },
    );
  }


  Widget buildPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _passwordController,
          obscureText: !_isPasswordVisible, // Toggle password visibility
          decoration: InputDecoration(
            hintText: 'Enter your password',
            hintStyle: const TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 14,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w400,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(
                color: Color(0xFF94A3B8), // Default border color
                width: 1.5,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(
                color: Color(0xFFA66943), // Focus border color
                width: 2.0,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(
                color: Colors.red, // Error border color
                width: 2.0,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(
                color: Colors.red, // Focus error border color
                width: 2.0,
              ),
            ),
            errorStyle: const TextStyle(
              color: Colors.red,
              fontSize: 12,
              fontWeight: FontWeight.w400,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12, vertical: 14,
            ),
            suffixIcon: IconButton(
              icon: Icon(
                _isPasswordVisible ? Icons.visibility_off : Icons.visibility,
                color: Color(0xFF94A3B8),
              ),
              onPressed: () {
                setState(() {
                  _isPasswordVisible = !_isPasswordVisible;
                });
              },
            ),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return '\u{2757}Password cannot be empty';
            }
            return null;
          },
        ),
      ],
    );
  }


  Widget buildContinueButton() {
    return ElevatedButton(
      onPressed: () async {
        _errorMessage = null;

        // Validate the form first
        if (_formKey.currentState!.validate()) {
          print('Valid Email: ${_emailController.text}');
          print('Valid Password: ${_passwordController.text}');

          try {
            // Firebase Authentication: Log the user in
            await loginUser(_emailController.text, _passwordController.text);

            // Fetch the logged-in user
            User? user = FirebaseAuth.instance.currentUser;

            if (user != null) {
              print('Login Successful: ${user.email}');

              try {
                // Query Firestore to check if the user exists in the 'users' collection
                QuerySnapshot userQuery = await FirebaseFirestore.instance
                    .collection('users')
                    .where('email', isEqualTo: user.email)
                    .get();

                if (userQuery.docs.isNotEmpty) {
                  // User exists, check the 'type' field
                  DocumentSnapshot userDoc = userQuery.docs.first;
                  print('User found: ${userDoc.id}');

                  String userType = userDoc['type']; // Get the 'type' field

                  // Navigate to the appropriate page based on 'type'
                  if (userType == 'user') {
                    // User is a regular user, navigate to homepage
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => HomeScreen(documentId: userDoc.id),
                      ),
                    );
                  } else if (userType == 'admin') {
                    // User is an admin, navigate to admin page
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => SetPriceScreen(),
                      ),
                    );
                  } else {
                    // Unknown type, show an error message
                    _errorMessage = 'Unknown user type.';
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(_errorMessage!),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                } else {
                  // User not found, navigate to registration page
                  print('User not found. Navigating to registration page.');
                  // TODO: navigate to register page
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => RegistrationScreen(),
                    ),
                  );
                }
              } catch (e) {
                print('Error checking user existence: $e');
                _errorMessage = 'An error occurred while checking the account.';
              }
            }
          } catch (e) {
            print('Login Error: $e');

            if (e is FirebaseAuthException) {
              switch (e.code) {
                case 'user-not-found':
                  _errorMessage = 'The email address is not registered.';
                  break;
                case 'wrong-password':
                  _errorMessage = 'The password is incorrect.';
                  break;
                case 'invalid-credential':
                  _errorMessage = 'The credentials are invalid or expired.';
                  break;
                case 'network-request-failed':
                  _errorMessage = 'Network error occurred. Please try again.';
                  break;
                default:
                  _errorMessage = 'An error occurred during login: ${e.message}';
              }
            } else {
              _errorMessage = 'An unexpected error occurred.';
            }
          }

          // Show the error message using a SnackBar if it's not null
          if (_errorMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(_errorMessage!),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: Color(0xFFA66943),
        fixedSize: const Size(342, 40),
      ),
      child: const Text(
        'Continue',
        style: TextStyle(color: Colors.white),
      ),
    );
  }
}


