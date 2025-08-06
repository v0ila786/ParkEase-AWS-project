import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:park_ease/Home.dart';
import 'SetPriceScreen.dart';
import 'auth.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'main.dart';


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
      home: const RegistrationScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

final ButtonStyle flatButtonStyle = TextButton.styleFrom(
  fixedSize: const Size(342, 40),
  padding: const EdgeInsets.symmetric(horizontal: 16),
  side: const BorderSide(width: 2, color: Color(0xFFE2E8F0)),
);

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key}); // Accept the mode in the constructor

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _hasUpperCase = false;
  bool _hasNumber = false;
  bool _hasSpecialChar = false;
  bool _isLongEnough = false;
  bool _isPasswordValid = false;
  bool _isPasswordVisible = false;

  @override
  void dispose() {
    _passwordController.removeListener(_checkPasswordStrength);
    _passwordController.dispose();
    super.dispose();
  }

  // Function to check the password strength
  void _checkPasswordStrength() {
    String password = _passwordController.text;

    setState(() {
      // Check password length (at least 8 characters)
      _isLongEnough = password.length >= 8;

      // Check if password contains at least 1 uppercase letter
      _hasUpperCase = RegExp(r'(?=.*[A-Z])').hasMatch(password);

      // Check if password contains at least 1 number
      _hasNumber = RegExp(r'(?=.*\d)').hasMatch(password);

      // Check if password contains at least 1 special character
      _hasSpecialChar =
          RegExp(r'(?=.*[!@#$%^&*(),.?":{}|<>])').hasMatch(password);

      // If all conditions are met, password is valid
      _isPasswordValid =
          _isLongEnough && _hasUpperCase && _hasNumber && _hasSpecialChar;
    });
  }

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
            const SizedBox(height: 0),
            const Text(
              "Register",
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
              "Sign up to continue",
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
            const SizedBox(height: 4),
            buildPasswordCriteria(),
            //const SizedBox(height: 2),
            Row(
              children: [
                const SizedBox(
                  width: 175,
                  child: Text(
                    "Already have an account? ", style: TextStyle(
                    color: Color(0xFF616161),
                    fontSize: 14,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w400,
                    height: 1.5,
                  ),),
                ),
                //const SizedBox(width: 0),
                buildLogInButton(),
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
            const SizedBox(height: 150),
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

            if (userQuery.docs.isEmpty) {
              // If the user is not found, add them to the 'users' collection
              await FirebaseFirestore.instance.collection('users').add({
                'email': user.email,
                'displayName': user.displayName,
                'photoURL': user.photoURL,
                'type': 'user', // Default type for new users
              });
              print("New user added to Firestore.");
            }

            // Get the user's document from Firestore
            DocumentSnapshot userDoc = await FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .get();

            String userType = userDoc['type'];

            if (userType == 'user') {
              // Navigate to homepage if the type is 'user'
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => HomeScreen(documentId: user.uid),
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

  Widget buildPasswordCriteria() {
    return Column(
      children: [
        _buildCriteriaRow('8 characters', _isLongEnough),
        _buildCriteriaRow('At least 1 uppercase letter', _hasUpperCase),
        _buildCriteriaRow('At least 1 number', _hasNumber),
        _buildCriteriaRow('At least one special character', _hasSpecialChar),
      ],
    );
  }

  Widget _buildCriteriaRow(String text, bool isValid) {
    return Row(
      children: [
        Icon(
          isValid ? Icons.check_circle_outline : Icons.highlight_off,
          color: isValid ? Colors.green : Colors.red,
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: TextStyle(
            color: isValid ? Colors.green : Colors.red,
            fontSize: 14,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w400,
            height: 1.5,
          ),
        ),
      ],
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
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        errorStyle: const TextStyle(
          color: Colors.red,
          fontSize: 12,
          fontWeight: FontWeight.w400,
        ),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 12, vertical: 14),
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
    return TextFormField(
      controller: _passwordController,
      obscureText: !_isPasswordVisible,
      decoration: InputDecoration(
        hintText: 'Enter your password',
        alignLabelWithHint: true,
        hintStyle: const TextStyle(
          color: Color(0xFF94A3B8),
          fontSize: 14,
          fontFamily: 'Inter',
          fontWeight: FontWeight.w400,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        errorStyle: const TextStyle(
          color: Colors.red,
          fontSize: 12,
          fontWeight: FontWeight.w400,
        ),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 12, vertical: 14),
        suffixIcon: IconButton(
          icon: Icon(
            _isPasswordVisible ? Icons.visibility_off : Icons.visibility,
            color: const Color(0xFF94A3B8),
          ),
          onPressed: () {
            setState(() {
              _isPasswordVisible = !_isPasswordVisible;
            });
          },
        ),
      ),

      onChanged: (value) {
        // This ensures the password strength check happens every time the password changes
        _checkPasswordStrength();
      },
      validator: (value) {
        if (value == null || value.isEmpty) {
          return '\u{2757}Password cannot be empty';
        }
        if (!_isPasswordValid) {
          return '\u{2757}Password is weak, check criteria';
        }
        return null;
      },
    );
  }


  Widget buildContinueButton() {
    return ElevatedButton(
      onPressed: () async {
        if (_formKey.currentState!.validate()) {
          String email = _emailController.text;
          String password = _passwordController.text;

          try {
            // Check if the email is already associated with any authentication method
            List<String> signInMethods =
            await FirebaseAuth.instance.fetchSignInMethodsForEmail(email);

            if (signInMethods.isNotEmpty) {
              // If the email is already in use, show a Snackbar and stop further execution
              print('This email is already associated with an account.');
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Email is already in use! Try logging in.'),
                  backgroundColor: Colors.red,
                ),
              );
              return; // Prevent further execution
            }

            // Register the user only if the email is new
            try {
              await FirebaseAuth.instance.createUserWithEmailAndPassword(
                email: email,
                password: password,
              );

              // Get the current user
              User? user = FirebaseAuth.instance.currentUser;

              if (user != null) {
                // Store the user's email and set 'type' to 'user' in Firestore
                await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
                  'email': email,
                  'type': 'user', // Default type
                });

                print("User Registered and Profile Created Successfully!");

                // Check the 'type' field after registration
                DocumentSnapshot userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
                String userType = userDoc['type'];

                if (userType == 'user') {
                  // Navigate to homepage if the type is 'user'
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => HomeScreen(documentId: user.uid)),
                  );
                } else if (userType == 'admin') {
                  // Navigate to admin page if the type is 'admin'
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => SetPriceScreen()),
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
              }
            } catch (e) {
              // Handle FirebaseAuthException explicitly for better error handling
              if (e is FirebaseAuthException) {
                print("Registration Error: ${e.message}");
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Registration failed: ${e.message}'),
                    backgroundColor: Colors.red,
                  ),
                );
              } else {
                throw e; // Re-throw any other exceptions
              }
            }
          } catch (e) {
            // Handle fetchSignInMethodsForEmail errors
            print("Error checking email: $e");
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Failed to verify email: $e'),
                backgroundColor: Colors.red,
              ),
            );
          }
        } else {
          print('Invalid Email or Password');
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



  Widget buildLogInButton() {
    return TextButton(
      onPressed: () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const LoginScreen(),
          ),
        );
      },
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
      ),
      child: const Text(
        'Log In',
        style: TextStyle(
          color: Color(0xFFA66943),
          fontSize: 14,
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w600,
          decoration: TextDecoration.underline,
        ),
      ),
    );
  }


}





